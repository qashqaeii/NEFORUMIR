
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/env.dart';
import '../../state/providers.dart';
import '../root.dart';
import 'setting_row.dart';

class WorkspaceSettingsSection extends ConsumerWidget {
  const WorkspaceSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final demo = ref.watch(isDemoProvider);
    return SettingsSection(title: 'Workspace', icon: Icons.science_outlined, children: [
      SettingSwitch(
        title: 'فضای کاری آزمایشی',
        description: Env.isWeb
            ? 'پیش‌نمایش وب همیشه آزمایشی است. برای انتشار واقعی، نشرینو را نصب کنید.'
            : 'حساب‌ها و پست‌های نمونه برای آشنایی با نشرینو. هیچ محتوایی واقعاً منتشر نمی‌شود. با غیرفعال کردن این حالت، حساب‌های واقعی بازمی‌گردند.',
        value: demo,
        onChanged: Env.isWeb ? null : (v) => NeforumRoot.of(context).setDemo(v),
      ),
    ]);
  }
}
