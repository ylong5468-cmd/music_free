import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/sources/jamendo_source.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _editJamendoClientId() async {
    final deps = AppScope.of(context);
    final controller = TextEditingController(
      text: deps.registry.jamendoClientId,
    );
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('配置 Jamendo Client ID'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '前往 devportal.jamendo.com 免费注册应用即可获取 Client ID，填在本地手机端即可直连曲库，留空则停用。',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                labelText: 'Client ID',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved != null) {
      await deps.registry.setJamendoClientId(saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          '音源管理与设置',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([deps.registry, deps.theme, deps.downloads]),
        builder: (context, _) {
          final infos = deps.registry.sourceInfos;
          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              Text(
                '直连音乐源插件',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              for (final info in infos)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: theme.colorScheme.outline.withAlpha(75),
                    ),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: Color(info.accentColorValue),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              info.name,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                        subtitle: Text('${info.subtitle}\n${info.description}'),
                        isThreeLine: true,
                        value: info.enabled,
                        onChanged: (val) async {
                          if (info.id == JamendoSource.sourceId &&
                              val &&
                              deps.registry.jamendoClientId.isEmpty) {
                            await _editJamendoClientId();
                            return;
                          }
                          await deps.registry.setSourceEnabled(info.id, val);
                        },
                      ),
                      if (info.id == JamendoSource.sourceId)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  deps.registry.jamendoClientId.isEmpty
                                      ? '未配置 Client ID'
                                      : '已配置 Client ID: ${deps.registry.jamendoClientId}',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                              TextButton(
                                onPressed: _editJamendoClientId,
                                child: const Text('设置'),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                '外观与本地存储',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: theme.colorScheme.outline.withAlpha(75),
                  ),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.brightness_6_rounded),
                      title: const Text('界面主题'),
                      trailing: SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('深色'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('浅色'),
                          ),
                        ],
                        selected: {deps.theme.themeMode == ThemeMode.light ? ThemeMode.light : ThemeMode.dark},
                        onSelectionChanged: (set) {
                          deps.theme.setThemeMode(set.first);
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.cleaning_services_rounded),
                      title: const Text('清空搜索历史'),
                      onTap: () async {
                        await deps.database.clearSearchHistory();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('已清空搜索历史')),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: theme.colorScheme.outline.withAlpha(75),
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '声屿 SoundHarbor · 纯本地架构说明',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 6),
                    Text(
                      '• 零服务器：App 全部逻辑运行在你的手机端，不依赖任何自建后端或中转服务器。\n'
                      '• 合法免费音源：默认接入 Internet Archive、Audius、Openverse 等公开授权音频库，仅在创作者或协议允许时开放免费下载。\n'
                      '• 离线优先：已下载曲目存入应用专属音频目录与本地 SQLite 数据库，播放时自动优先读取本地文件。',
                      style: TextStyle(fontSize: 12.5, height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
