// NEFORUM browser extension: content script entry. When NEFORUM has a
// hand-off waiting for this site, it shows the panel, fetches the media
// through the background script, fills in the composer with the site's
// recipe and tells NEFORUM how it went. When the job allows it, the user's
// own Ctrl+Enter (⌘+Enter) or Post now click presses the site's Post button.
// When NEFORUM marked the job automatic (the user turned on automatic
// posting for this site), the extension presses Post itself after a
// 3-second countdown the user can stop, only when everything was filled
// in, and only while NEFORUM still says this page posts that job.

(() => {
  const NF = (globalThis.NEFORUM_EXT ??= {});
  if (NF.main) return;
  NF.main = true;

  const api = globalThis.browser ?? globalThis.chrome;
  const { waitFor, findEditor, editableOf, insertText, attachFiles, setInputFiles, findFileInput, isSearchField, sleep, enabled, findPostButton, namesOf, waitPosted, pressPost, visible } = NF.fill;

  /** How long an automatic job's countdown lasts before Post is pressed. */
  const COUNTDOWN_SECONDS = 3;

  /**
   * This page's id, sent with every job request: NEFORUM lets only one page
   * post an automatic job (the first page of the right browser to ask for
   * it), never a second tab of the site.
   */
  const PAGE = Array.from(crypto.getRandomValues(new Uint8Array(12)), (b) => b.toString(16).padStart(2, '0')).join('');

  async function ask(type, extra = {}) {
    const r = await api.runtime.sendMessage({ type, ...extra });
    if (!r?.ok) throw Object.assign(new Error(r?.error ?? 'افزونه پاسخ نداد.'), { code: r?.code });
    return r.value;
  }

  /** NEFORUM's job for this page as it is now; null when there is none (or no answer). */
  async function jobNow() {
    try {
      const job = (await ask('job', { host: location.host, page: PAGE })).job ?? null;
      const supported = new Set(['x', 'threads', 'facebook', 'linkedin', 'instagram', 'tiktok', 'youtube_posts', 'pinterest', 'youtube', 'telegram', 'whatsapp', 'wordpress']);
      return job && supported.has(job.platformId) ? job : null;
    } catch {
      return null;
    }
  }

  /** sessionStorage for this tab, which may be blocked: then nothing is kept. */
  function stored(key) {
    try {
      return sessionStorage.getItem(key);
    } catch {
      return null;
    }
  }

  function remember(key, value = '1') {
    try {
      sessionStorage.setItem(key, value);
    } catch {
      // Storage blocked: the flags in this script still hold for this page.
    }
  }

  /** The editable field the user clicked last (outside our panel; never a search box). */
  let lastField = null;
  document.addEventListener('focusin', (e) => {
    const f = editableOf(e.target);
    if (f && !isSearchField(f)) lastField = f;
  }, true);

  /** Fetches the job's files as File objects, chunk by chunk. */
  function loadMedia(job, onProgress) {
    return new Promise((resolve, reject) => {
      const port = api.runtime.connect({ name: 'neforum-media' });
      const files = [];
      let parts = [];
      let next = 0;
      const request = () => {
        if (next >= job.media.length) {
          port.disconnect();
          resolve(files);
          return;
        }
        onProgress?.(next);
        port.postMessage({ jobId: job.id, index: job.media[next].index });
      };
      port.onMessage.addListener((m) => {
        if (m.error) {
          port.disconnect();
          reject(new Error(m.error));
          return;
        }
        const bin = atob(m.data);
        const bytes = new Uint8Array(bin.length);
        for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
        parts.push(bytes);
        if (!m.done) return;
        const info = job.media[next];
        files.push(new File(parts, info.name, { type: info.mimeType || m.type }));
        parts = [];
        next++;
        request();
      });
      port.onDisconnect.addListener(() => {
        if (next < job.media.length) reject(new Error('افزونه هنگام دریافت فایل‌ها متوقف شد.'));
      });
      request();
    });
  }

  let busy = false;
  let files = null;

  /** The editor the text went into, and what the last fill reported. */
  let lastEditor = null;
  let lastResult = null;

  /** The files already attached on this page (names and sizes), so a refill does not add them twice. */
  let attached = null;
  const mediaKey = (job) => JSON.stringify((job.media ?? []).map((m) => [m.name, m.size]));

  /** The other parts of the thread were added on this page, so a refill does not add them twice. */
  let partsAdded = false;

  /** The thread's parts (the first one included), or null for a single post. */
  const partsOf = (job) => (Array.isArray(job.parts) && job.parts.length > 1 ? job.parts : null);

  /**
   * Tells NEFORUM what happened ([extra] goes over the last fill's result).
   * The page id goes with it: NEFORUM takes how automatic posting stands
   * only from the page that posts the job, never from another tab of the
   * site. When NEFORUM does not take it (the hand-off was closed or replaced
   * there), the panel says so: NEFORUM does not know what happened here.
   */
  function report(job, extra = {}) {
    const result = { ...(lastResult ?? { status: 'filled', text: !!job.text, media: job.media?.length ?? 0, message: '' }), ...extra, page: PAGE };
    return ask('result', { jobId: job.id, result }).then(
      () => true,
      (e) => {
        if (current?.job.id === job.id) {
          current.panel.set(`نشرینو گزارش را نپذیرفت: ${e.message}${extra.posted ? ' اگر پست منتشر شده، در نشرینو آن را منتشرشده علامت بزنید.' : ''}`, 'warn');
        }
        return false;
      },
    );
  }

  /**
   * Fills in the composer. [refill]: the user asked again, so NEFORUM's text
   * replaces what is in the box and files already attached are not added again.
   * [automatic]: this fill may end in automatic posting; the result says
   * whether it will ('countdown') or why not ('manual'). Returns that.
   */
  async function fill(job, panel, { refill = false, automatic = false } = {}) {
    if (busy) return null;
    busy = true;
    const recipe = NF.recipeFor(job.platformId);
    const root = () => recipe.root?.() ?? document;
    const parts = partsOf(job);
    // Nothing is in until it went in (a composer that would not open fills nothing).
    const done = { text: !job.text, media: 0, title: !job.title, problems: [], notes: [] };
    let titleExpected = false;
    try {
      panel.set('در حال باز کردن ویرایشگر…');
      await recipe.open?.(job);
      // What goes into the text box: what the recipe says, else the first
      // part of a thread (the others get boxes of their own), else the text.
      const text = recipe.textFor ? recipe.textFor(job) : parts ? parts[0] : job.text;
      done.text = !text;

      if (job.media?.length && !files) {
        files = await loadMedia(job, (i) => panel.set(`در حال دریافت فایل ${i + 1} از ${job.media.length} از نشرینو…`));
      }

      const doText = async () => {
        if (!text) return;
        panel.set('در حال درج متن…');
        const editor = (await recipe.editor?.()) ?? (await waitFor(() => findEditor(root()), { timeout: 8000 }));
        if (!editor) {
          done.problems.push('کادر متن پیدا نشد؛ روی آن کلیک و درج متن را انتخاب کنید.');
          return;
        }
        lastEditor = editor;
        done.text = !!(await insertText(editor, text, { replace: !!recipe.replaceText || refill, typeFirst: !!recipe.typeFirst }));
        if (!done.text) done.problems.push('درج متن ناموفق بود؛ کادر را انتخاب کنید و درج متن یا Ctrl+V را بزنید.');
      };

      const doTitle = async () => {
        const title = recipe.titleFor?.(job) ?? job.title;
        if (!title || !recipe.title) return;
        titleExpected = true;
        panel.set('در حال درج عنوان…');
        const field = await recipe.title();
        done.title = !!(field && (await insertText(field, title, { replace: !!recipe.replaceTitle || refill })));
      };

      const doMedia = async () => {
        if (!files?.length) return;
        if (refill && attached === mediaKey(job)) {
          done.media = files.length;
          done.notes.push('فایل‌ها قبلاً اضافه شده‌اند؛ دوباره اضافه نشدند (پیوست برای افزودن مجدد).');
          return;
        }
        panel.set(`در حال افزودن ${files.length} فایل…`);
        // A recipe that places the files itself (an image poll: one per answer).
        if (await recipe.attach?.(files, job)) {
          done.media = files.length;
          attached = mediaKey(job);
          return;
        }
        let how = null;
        // attachOnly: the recipe's own way is the only one (another could
        // add the files a second time, or say so without adding them).
        if (!recipe.attachOnly) {
          await recipe.beforeMedia?.();
          await sleep(300);
          const input = recipe.fileInput?.();
          if (input && setInputFiles(input, files)) how = 'input';
          if (!how) how = await attachFiles(files, { root: root(), editor: findEditor(root()), prefer: recipe.prefer });
        }
        if (how) {
          done.media = files.length;
          attached = mediaKey(job);
          await recipe.afterMedia?.();
        } else {
          done.problems.push(recipe.mediaHelp?.(files) ?? 'افزودن فایل‌ها ممکن نشد؛ گزینه رسانه را باز و دوباره پیوست را بزنید یا فایل‌های ذخیره‌شده در دانلودها را بکشید.');
        }
      };

      // The site's own fields: tags, poll answers, age rating, AI labels.
      const doFields = async () => {
        if (!recipe.fields) return;
        panel.set('در حال تکمیل سایر فیلدها…');
        const r = await recipe.fields(job, files ?? []);
        if (!r) return;
        done.notes.push(...(r.lines ?? []));
        done.problems.push(...(r.problems ?? []));
        if (r.title) done.title = true;
      };

      // The other parts of a thread, each in a post box of its own.
      const doParts = async () => {
        if (!parts) return;
        if (refill && partsAdded) {
          done.notes.push('سایر بخش‌های رشته قبلاً اضافه شده‌اند و تکرار نشدند.');
          return;
        }
        if (!recipe.addPart) {
          done.problems.push(`این ویرایشگر هر بار یک پست می‌پذیرد؛ ${parts.length - 1} بخش دیگر را به‌صورت پاسخ منتشر کنید (در همین پنل موجودند).`);
          return;
        }
        let added = 0;
        for (let i = 1; i < parts.length; i++) {
          panel.set(`در حال افزودن بخش ${i + 1} از ${parts.length}…`);
          const box = await recipe.addPart(i);
          // Each part has a box of its own: what an earlier part says does
          // not mean this one is in already.
          if (!box || !(await insertText(box, parts[i], { fieldOnly: true }))) break;
          added++;
        }
        if (added > 0) partsAdded = true;
        if (added === parts.length - 1) done.notes.push(`تمام ${parts.length} بخش رشته تکمیل شدند.`);
        else if (added > 0) done.problems.push(`فقط ${added + 1} از ${parts.length} بخش اضافه شد؛ بقیه را از این پنل وارد کنید.`);
        else done.problems.push(`افزودن ${parts.length - 1} بخش دیگر ناموفق بود؛ آن‌ها را به‌صورت پاسخ منتشر کنید.`);
      };

      // Media goes with the first post of a thread, so before the other parts.
      const steps = recipe.mediaFirst ? [doMedia, doTitle, doText, doFields, doParts] : [doTitle, doText, doMedia, doFields, doParts];
      for (const step of steps) await step();
    } catch (e) {
      done.problems.push(e.message || String(e));
    } finally {
      busy = false;
    }

    const lines = [];
    if (job.text) lines.push(done.text ? 'متن درج شد.' : 'متن درج نشد.');
    if (job.title) lines.push(done.title ? 'عنوان درج شد.' : 'عنوان را دستی اضافه کنید.');
    if (job.media?.length) lines.push(done.media ? `${done.media} فایل اضافه شد.` : 'فایل‌ها اضافه نشدند.');
    lines.push(...done.notes, ...done.problems);
    const all = done.text && (!job.media?.length || done.media > 0) && (!titleExpected || done.title);
    const status = all && !done.problems.length ? 'filled' : done.text || done.media ? 'partial' : 'failed';
    lastResult = { status, text: done.text, media: done.media, message: done.problems.join(' ') };

    // Automatic posting goes ahead only when everything went in and the site
    // asks for nothing only the user can decide.
    let state = null;
    if (automatic) {
      const why = status !== 'filled' ? 'فرم کامل نشد.' : recipe.manualPublish ?? null;
      state = why ? 'manual' : 'countdown';
      lastResult.automatic = state;
      if (why) lastResult.message = [why, lastResult.message].filter(Boolean).join(' ');
    }
    const check = job.quickPost ? `بررسی کنید و برای انتشار ${NF.postKeys} را بزنید.` : 'بررسی کنید و انتشار را بزنید.';
    panel.done({
      headline:
        state === 'countdown'
          ? `فرم تکمیل شد؛ انتشار در ${job.platformName} تا ${COUNTDOWN_SECONDS} ثانیه دیگر…`
          : state === 'manual'
            ? status === 'filled'
              ? `فرم تکمیل شد؛ انتشار خودکار انجام نشد. ${recipe.manualPublish}`
              : 'فرم ناقص است؛ انتشار خودکار انجام نشد. فرم را تکمیل و انتشار را بزنید.'
            : status === 'filled'
              ? `فرم تکمیل شد. ${check}`
              : status === 'partial'
                ? 'فرم تا حدی تکمیل شد.'
                : 'تکمیل فرم این صفحه ناموفق بود.',
      tone: status === 'filled' ? 'ok' : status === 'partial' ? 'warn' : 'err',
      lines,
    });
    if (!posted) panel.setPost(state === 'countdown' ? 'busy' : job.quickPost ? 'ready' : 'off');
    report(job);
    return state;
  }

  /**
   * The panel's Attach: the files go where the composer takes them, the way
   * a person would add them. The recipe's own way first (an image poll), then
   * its photo option (YouTube's image button, whose file input takes them),
   * then the composer's file input, a paste or a drop on the composer (never
   * on a search box); for an attachOnly recipe, its own way alone. When none
   * takes them, the site's own file window opens (this runs from the user's
   * click), so they can pick the files there.
   * Returns how: 'options', 'input', 'paste', 'drop', 'picker', or null.
   */
  async function attachNow(job, list) {
    const recipe = NF.recipeFor(job.platformId);
    const root = recipe.root?.() ?? document;
    const placed = await recipe.attach?.(list, job);
    if (placed) return placed;
    if (!recipe.attachOnly) {
      await recipe.beforeMedia?.();
      const input = recipe.fileInput?.() ?? findFileInput(list, root);
      if (input && setInputFiles(input, list)) {
        await recipe.afterMedia?.();
        return 'input';
      }
      const editor = lastEditor?.isConnected ? lastEditor : lastField?.isConnected ? lastField : findEditor(root);
      const how = await attachFiles(list, { root, editor, prefer: recipe.prefer });
      if (how) {
        await recipe.afterMedia?.();
        return how;
      }
    }
    const picker = recipe.fileInput?.() ?? findFileInput(list, document) ?? document.querySelector('input[type="file"]:not([disabled])');
    if (!picker) return null;
    picker.click();
    return 'picker';
  }

  // ---- posting: the user's own key press or click, or an automatic job ------

  /** The job and panel on this page; [ready]: filling is over, posting may start. */
  let current = null;
  let posting = false;
  let posted = false;
  let counting = false;
  let stopRequested = false;

  /**
   * An automatic job is under way on this page, from the start of its fill
   * to the end of its press: Stop or Esc at any point keeps it unposted, as
   * the panel says.
   */
  let automaticRun = false;

  /** Where this job's Post button is: { button, scope, before } or null. */
  function locate(job) {
    const recipe = NF.recipeFor(job.platformId);
    const root = recipe.postRoot?.() ?? recipe.root?.() ?? document;
    const editor = lastEditor?.isConnected ? lastEditor : findEditor(root);
    const found = findPostButton({ from: editor, root, selectors: recipe.postSelectors ?? [], words: recipe.postWords, pattern: recipe.postPattern ?? null });
    if (found) return { ...found, editor };
    // A Next screen before Post (Facebook): pressing Next is part of posting.
    const next = recipe.beforePostWords && findPostButton({ from: editor, root, words: recipe.beforePostWords });
    return next ? { ...next, editor, before: true } : null;
  }

  /** Is the user typing somewhere else on the page (a search box, a chat)? */
  function focusedElsewhere(scope) {
    const ae = document.activeElement;
    if (!ae || ae === document.body || ae === document.documentElement || ae.id === 'neforum-ext-panel') return false;
    return !scope.contains(ae);
  }

  /** The dialog on top, if one is open. */
  const topDialog = () => [...document.querySelectorAll('[role="dialog"], [role="alertdialog"], dialog[open]')].filter(visible).pop() ?? null;

  /**
   * After Post: some sites ask once more in a dialog ("Upload 3 photos?",
   * "Did you check the ratings?"). Presses the recipe's confirming button
   * there, once, when one appears, unless the user pressed Stop or Esc
   * since Post: then the question stays for the user to answer.
   */
  async function confirmAfterPost(job, pressed) {
    const words = NF.recipeFor(job.platformId).afterPostWords;
    if (!words?.length) return;
    const found = await waitFor(() => {
      if (stopRequested) return 'stop';
      const d = topDialog();
      const b = d && findPostButton({ root: d, words });
      return b && b.button !== pressed && enabled(b.button) ? b : null;
    }, { timeout: 4000, interval: 200 });
    if (found && found !== 'stop') pressPost(found.button);
  }

  /**
   * Presses Post: waits while it is greyed out (an upload still running),
   * goes through a Next screen if there is one, presses Post once, then
   * watches for the composer to close and tells NEFORUM. Returns what
   * happened: 'posted', 'pressed' (no sign it went), 'stopped', 'greyed'
   * (stayed greyed out), 'missing' (no Post button), 'withdrawn' (an
   * automatic job NEFORUM no longer has this page post) or 'busy'.
   * [automatic]: no key press or click of the user's; before every press
   * NEFORUM is asked again whether this page still posts the job (the user
   * may have closed the hand-off there, opened it again or cancelled the run
   * while an upload kept Post greyed out). A Stop or Esc is honoured up to
   * the press itself, during that question too.
   */
  async function postNow(target, { automatic = false } = {}) {
    const c = current;
    if (!c || posting || posted) return 'busy';
    const { job, panel } = c;
    posting = true;
    // A press of the user's own starts afresh; an automatic one keeps a Stop
    // or Esc pressed since its fill began.
    if (!automatic) stopRequested = false;
    panel.setPost('busy');
    const stopped = () => stopRequested;
    // Pressable, and the site's uploads are over (a recipe's busy(): Locals
    // may not grey Publish out while a file is still uploading).
    const recipe = NF.recipeFor(job.platformId);
    const ready = (button) => enabled(button) && !recipe.busy?.();
    /** True while NEFORUM still has this page post the automatic job; otherwise says so and stops. */
    const stillAutomatic = async () => {
      if (!automatic) return true;
      const fresh = await jobNow();
      const same = fresh?.id === job.id;
      if (same && fresh.autoPost === true && fresh.preferred !== false) return true;
      panel.set(same ? 'نشرینو انتشار خودکار را متوقف کرد؛ چیزی منتشر نشد.' : 'درخواست انتشار دیگر در نشرینو موجود نیست؛ چیزی منتشر نشد.', 'warn');
      panel.setPost(same && job.quickPost ? 'ready' : 'off');
      if (same) report(job, { automatic: 'stopped', message: 'نشرینو قبل از زدن دکمه انتشار، عملیات را متوقف کرد.' });
      return false;
    };
    /**
     * Right before a press: 'go', 'withdrawn' (NEFORUM no longer has this
     * page post the job) or 'stopped'. Asking NEFORUM can take seconds (its
     * background script may have to start again and find NEFORUM's port),
     * and the user may press Stop or Esc meanwhile.
     */
    const mayPress = async () => {
      if (!(await stillAutomatic())) return 'withdrawn';
      if (!stopped()) return 'go';
      panel.set('متوقف شد؛ چیزی منتشر نشد.', 'warn');
      panel.setPost('ready');
      return 'stopped';
    };
    try {
      let t = target ?? locate(job);
      for (let step = 0; step < 3 && t; step++) {
        if (!ready(t.button)) {
          panel.set(`در انتظار آماده‌شدن ${job.platformName} (ممکن است بارگذاری ادامه داشته باشد)… برای توقف Esc را بزنید.`);
          t = await waitFor(() => {
            if (stopped()) return 'stop';
            const again = locate(job);
            return again && ready(again.button) ? again : null;
          }, { timeout: 180000, interval: 300 });
          if (t === 'stop' || !t) {
            panel.set(t ? 'متوقف شد؛ چیزی منتشر نشد.' : 'دکمه انتشار غیرفعال باقی ماند؛ صفحه را بررسی و دستی منتشر کنید.', 'warn');
            panel.setPost('ready');
            return t ? 'stopped' : 'greyed';
          }
        }
        if (stopped()) {
          panel.set('متوقف شد؛ چیزی منتشر نشد.', 'warn');
          panel.setPost('ready');
          return 'stopped';
        }
        if (!t.before) break;
        // The Next screen: press it, then find Post on the next screen.
        const next = await mayPress();
        if (next !== 'go') return next;
        pressPost(t.button);
        panel.set('در حال رفتن به مرحله آخر…');
        const after = await waitFor(() => (stopped() ? 'stop' : (() => {
          const x = locate(job);
          return x && !x.before ? x : null;
        })()), { timeout: 10000 });
        t = after === 'stop' ? null : after;
        if (!t) {
          panel.set(after === 'stop' ? 'متوقف شد؛ چیزی منتشر نشد.' : 'دکمه انتشار در مرحله بعد پیدا نشد؛ دستی آن را بزنید.', 'warn');
          panel.setPost(after === 'stop' ? 'ready' : 'off');
          return after === 'stop' ? 'stopped' : 'missing';
        }
      }
      if (!t) {
        panel.set('دکمه انتشار پیدا نشد؛ دستی آن را بزنید.', 'warn');
        panel.setPost('ready');
        return 'missing';
      }

      const go = await mayPress();
      if (go !== 'go') return go;
      // Once per hand-off, even if the page is reloaded. Where it was pressed
      // from goes with it: a Post that sends a form the classic way loads a
      // new page before this script can report, so that page reports it.
      posted = true;
      remember(`neforum-posted-${job.id}`, JSON.stringify({ from: location.href, at: Date.now() }));
      panel.set('در حال انتشار…');
      pressPost(t.button);
      await confirmAfterPost(job, t.button);
      const ok = await waitPosted({ button: t.button, editor: t.editor, text: job.text, posted: NF.recipeFor(job.platformId).postedPattern ?? null });
      panel.done({
        headline: ok ? `در ${job.platformName} منتشر شد.` : 'دکمه انتشار زده شد.',
        tone: ok ? 'ok' : 'warn',
        lines: ok ? [] : [`${job.platformName} did not close the composer. Check the page: it may want something else first. If the post did not go, press its Post button.`],
      });
      panel.setPost(ok ? 'done' : 'off');
      remember(`neforum-reported-${job.id}`);
      report(job, { posted: ok ? 'confirmed' : 'pressed' });
      return ok ? 'posted' : 'pressed';
    } finally {
      posting = false;
    }
  }

  /**
   * Counts down on the panel; false when the user stopped it (Stop or Esc),
   * there or while the page was being filled in.
   */
  async function countdown(job, panel, seconds) {
    counting = true;
    panel.setPost('busy');
    try {
      for (let s = seconds; s > 0; s--) {
        panel.set(`انتشار در ${job.platformName} تا ${s} ثانیه دیگر… توقف یا Esc مانع انتشار می‌شود.`);
        for (let tick = 0; tick < 10; tick++) {
          if (stopRequested) return false;
          await sleep(100);
        }
      }
      return !stopRequested;
    } finally {
      counting = false;
    }
  }

  /**
   * An automatic job, filled in completely: the countdown, then Post. Tells
   * NEFORUM when it did not post, so the hand-off goes back to the user.
   */
  async function postAutomatically(job, panel) {
    if (!(await countdown(job, panel, COUNTDOWN_SECONDS))) {
      panel.set('متوقف شد؛ چیزی منتشر نشد. پست را بررسی و دستی منتشر کنید.', 'warn');
      panel.setPost(job.quickPost ? 'ready' : 'off');
      report(job, { automatic: 'stopped', message: 'پیش از انتشار در صفحه متوقف شد.' });
      return;
    }
    const outcome = await postNow(null, { automatic: true });
    if (outcome === 'posted' || outcome === 'pressed' || outcome === 'withdrawn' || outcome === 'busy') return;
    report(job, {
      automatic: outcome === 'stopped' ? 'stopped' : 'manual',
      message: {
        stopped: 'پیش از انتشار در صفحه متوقف شد.',
        greyed: `${job.platformName}'s Post button stayed greyed out.`,
        missing: `Could not find ${job.platformName}'s Post button.`,
      }[outcome] ?? '',
    });
  }

  // Ctrl+Enter (⌘+Enter): a real key press only (scripts' events are not trusted).
  addEventListener('keydown', (e) => {
    if (!e.isTrusted || e.repeat || e.isComposing) return;
    if (e.key === 'Escape' && (posting || counting || automaticRun)) {
      stopRequested = true;
      return;
    }
    if (e.key !== 'Enter' || !(e.ctrlKey || e.metaKey) || e.altKey || e.shiftKey) return;
    const c = current;
    if (!c?.ready || !c.job.quickPost || posted) return;
    const swallow = () => {
      e.preventDefault();
      e.stopImmediatePropagation();
    };
    if (posting || counting) return swallow();
    if (busy) {
      swallow();
      c.panel.set(`فرم در حال تکمیل است؛ پس از پایان دوباره ${NF.postKeys} را بزنید.`, 'warn');
      return;
    }
    const target = locate(c.job);
    // No button found: leave the key to the site (some post on Ctrl+Enter themselves).
    if (!target) {
      c.panel.set(`دکمه انتشار ${c.job.platformName} پیدا نشد؛ آن را در صفحه بزنید. اگر نشرینو انتشار را تشخیص نداد، «منتشر کردم» را انتخاب کنید.`, 'warn');
      return;
    }
    if (focusedElsewhere(target.scope)) return;
    swallow();
    postNow(target);
  }, true);

  // ---- the user's own Post, and "I posted it" ---------------------------------

  /** Is [button] this job's Post button (the recipe's, or one that says Post)? */
  function isPostButton(job, button) {
    const recipe = NF.recipeFor(job.platformId);
    if ((recipe.postSelectors ?? []).some((s) => button.matches(s) || button.closest(s) || button.querySelector(s))) return true;
    const words = new Set((recipe.postWords ?? ['post', 'post now', 'publish']).map((w) => w.toLowerCase()));
    if (namesOf(button).some((n) => words.has(n) || recipe.postPattern?.test(n))) return true;
    return locate(job)?.button === button;
  }

  /** The post is up: done on the panel, once, and told to NEFORUM ([how]: 'confirmed' or 'user'). */
  function markDone(job, panel, how) {
    if (posted) return;
    posted = true;
    remember(`neforum-posted-${job.id}`, JSON.stringify({ from: location.href, at: Date.now() }));
    remember(`neforum-reported-${job.id}`);
    panel.done({
      headline: how === 'user' ? `انتشار در ${job.platformName} تأیید شد.` : `در ${job.platformName} منتشر شد.`,
      tone: 'ok',
      lines: ['نشرینو به مقصد بعدی می‌رود.'],
    });
    panel.setPost('done');
    report(job, { posted: how });
  }

  /**
   * The user pressed the site's Post button themselves (a real click): the
   * extension pressed nothing, so it only watches. When the composer closes
   * or the page says the post is up, NEFORUM is told, as after Post now.
   */
  let watching = false;
  document.addEventListener('click', (e) => {
    const c = current;
    if (!e.isTrusted || !c?.ready || posted || posting || counting || watching) return;
    const button = (e.composedPath?.() ?? [e.target]).find((n) => n?.matches?.('button, [role="button"], input[type="submit"]'));
    if (!button || button.closest('#neforum-ext-panel') || !isPostButton(c.job, button)) return;
    watching = true;
    const { job, panel } = c;
    const recipe = NF.recipeFor(job.platformId);
    const editor = lastEditor?.isConnected ? lastEditor : null;
    waitPosted({ button, editor, text: job.text, timeout: 60000, posted: recipe.postedPattern ?? null }).then((ok) => {
      watching = false;
      if (ok && current?.job.id === job.id) markDone(job, panel, 'confirmed');
    });
  }, true);

  /** The newest job for this page (NEFORUM's "Fill in again" makes a new one). */
  async function latest(job) {
    const fresh = await jobNow();
    if (fresh && fresh.id !== job.id) {
      files = null;
      return fresh;
    }
    // Keep the job we have.
    return job;
  }

  async function start(trigger) {
    let job = null;
    try {
      ({ job } = await ask('job', { host: location.host, page: PAGE }));
    } catch (e) {
      if (trigger === 'popup') alert(`NEFORUM: ${e.message}`);
      return;
    }
    if (!job) {
      if (trigger === 'popup') alert('نشرینو: پستی برای این سایت در انتظار نیست؛ انتشار دستی را در نشرینو باز و «باز کردن» را بزنید.');
      return;
    }
    // NEFORUM opened the page in another browser (the user's first choice):
    // that one fills it in. Here only "Fill in this page" does.
    if (trigger === 'auto' && job.preferred === false) return;

    const pressed = stored(`neforum-posted-${job.id}`);
    posted = !!pressed;
    const panel = NF.panel.mount(job, {
      fill: async () => {
        job = await latest(job);
        await fill(job, panel, { refill: true });
      },
      insertText: async () => {
        const target = lastField ?? findEditor(document);
        const ok = target && (await insertText(target, job.text));
        panel.set(ok ? 'متن درج شد.' : 'ابتدا کادر متن را انتخاب کنید و سپس درج متن را بزنید.', ok ? 'ok' : 'warn');
      },
      attach: async () => {
        job = await latest(job);
        files ??= await loadMedia(job);
        const how = await attachNow(job, files);
        if (how && how !== 'picker') attached = mediaKey(job);
        panel.set(
          how === 'picker'
            ? `فایل‌ها را در پنجره بازشده انتخاب کنید؛ رسانه‌های ذخیره‌شده نشرینو در پوشه دانلودها قرار دارند.`
            : how
              ? 'فایل‌ها اضافه شدند.'
              : 'گزینه تصویر یا ویدیو را در ویرایشگر باز کنید و دوباره پیوست را بزنید.',
          how && how !== 'picker' ? 'ok' : 'warn',
        );
      },
      markPosted: () => {
        if (busy) return panel.set('فرم در حال تکمیل است؛ پس از پایان دوباره «منتشر کردم» را بزنید.', 'warn');
        markDone(job, panel, 'user');
      },
      insertSnippet: async (text) => {
        const target = lastField;
        const ok = target && (await insertText(target, text));
        panel.set(ok ? 'درج شد.' : 'ابتدا فیلد را انتخاب کنید و سپس درج را بزنید.', ok ? 'ok' : 'warn');
      },
      post: () => {
        if (busy) return panel.set(`فرم در حال تکمیل است؛ پس از پایان دوباره انتشار فوری را بزنید.`, 'warn');
        postNow(null);
      },
      stop: () => {
        stopRequested = true;
      },
    });
    current = { job, panel, ready: false };
    if (posted) {
      panel.set('قبلاً از این صفحه منتشر شده است.', 'ok');
      panel.setPost('done');
      // Post was pressed on the page before this one, and sent it away (a
      // form posted the classic way) before it could tell NEFORUM: this page
      // does, once. A new address means the site moved on: the post went.
      if (!stored(`neforum-reported-${job.id}`)) {
        remember(`neforum-reported-${job.id}`);
        let from = null;
        try {
          from = JSON.parse(pressed)?.from ?? null;
        } catch {
          from = null;
        }
        report(job, { posted: from && from !== location.href ? 'confirmed' : 'pressed' });
      }
      return;
    }

    // Fill in once per hand-off automatically (once per page, for a form
    // over several pages); again only when asked.
    const recipe = NF.recipeFor(job.platformId);
    const key = recipe.stepPages ? `neforum-filled-${job.id}-${location.pathname}` : `neforum-filled-${job.id}`;
    const filledBefore = !!stored(key);
    if (trigger === 'auto' && filledBefore) {
      panel.set(job.quickPost ? `فرم قبلاً تکمیل شده است؛ برای انتشار ${NF.postKeys} را بزنید یا در صورت نقص تکمیل مجدد کنید.` : 'فرم قبلاً تکمیل شده است؛ در صورت نقص تکمیل مجدد کنید.');
      current.ready = true;
      panel.setPost(job.quickPost ? 'ready' : 'off');
      return;
    }
    // Where storage is blocked the panel still works; a reload may fill in twice.
    remember(key);
    if (document.readyState !== 'complete') await new Promise((r) => addEventListener('load', r, { once: true }));
    await sleep(800); // let the site's own scripts build the composer
    // Automatic posting only for a job NEFORUM marked so for this page (the
    // first page of the browser it opened the page in to ask), and only on
    // its first fill here.
    const automatic = job.autoPost === true && job.preferred !== false && !filledBefore;
    if (automatic) {
      // From the start of the fill, Stop (shown from now) or Esc keeps it
      // unposted.
      stopRequested = false;
      automaticRun = true;
      panel.setPost('busy');
    }
    try {
      const state = await fill(job, panel, { automatic });
      current.ready = true;
      if (state === 'countdown') await postAutomatically(job, panel);
    } finally {
      if (automatic) automaticRun = false;
    }
  }

  api.runtime.onMessage.addListener((msg) => {
    if (msg?.type === 'fillNow') start('popup');
  });
  // Injected from the popup ("Fill in this page"): wait for its fillNow.
  if (!NF.manual) start('auto');
})();
