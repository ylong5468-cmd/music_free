import 'package:flutter/material.dart';
import 'package:sound_harbor/app_scope.dart';
import 'package:sound_harbor/sources/jamendo_source.dart';
import 'package:sound_harbor/sources/kugou_source.dart';
import 'package:sound_harbor/ui/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Future<void> _editKugouApiUrl() async {
    final registry = AppScope.of(context).registry;
    final formKey = GlobalKey<FormState>();
    var apiUrl = registry.kugouApiUrl;
    final saved = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('配置酷狗 API'),
        content: Form(
          key: formKey,
          child: TextFormField(
            initialValue: apiUrl,
            keyboardType: TextInputType.url,
            autocorrect: false,
            decoration: const InputDecoration(
              labelText: '服务地址',
              hintText: 'http://192.168.1.10:3000',
              helperText: '填写手机可访问的 KuGouMusicApi 地址，留空可停用。',
              helperMaxLines: 2,
              border: OutlineInputBorder(),
            ),
            validator: (value) {
              final url = (value ?? '').trim();
              if (url.isEmpty || KugouSource.parseApiUrl(url) != null) {
                return null;
              }
              return '请输入 HTTP 或 HTTPS 服务地址';
            },
            onSaved: (value) => apiUrl = (value ?? '').trim(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final form = formKey.currentState!;
              if (!form.validate()) return;
              form.save();
              Navigator.pop(ctx, apiUrl);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
    if (saved != null) await registry.setKugouApiUrl(saved);
  }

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
              '前往 devportal.jamendo.com 免费注册应用即可获取 Client ID，填入手机端即可直连启用。',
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
    final crimson = AppTheme.crimson(context);
    final secondaryText = AppTheme.secondaryText(context);
    final groupSurface = AppTheme.surfaceGroup(context);
    final separatorColor = AppTheme.separator(context);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable:
              Listenable.merge([deps.registry, deps.theme, deps.downloads]),
          builder: (context, _) {
            final infos = deps.registry.sourceInfos;
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                    child: Text(
                      '音源',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 16, 6),
                    child: Text(
                      '直连音乐源插件',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: secondaryText,
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: groupSurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < infos.length; i++) ...[
                          SwitchListTile(
                            activeTrackColor: crimson,
                            title: Row(
                              children: [
                                Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    color: AppTheme.sourceBadgeColor(
                                      infos[i].id,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  infos[i].name,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Text(
                              '${infos[i].subtitle}\n${infos[i].description}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: secondaryText,
                              ),
                            ),
                            isThreeLine: true,
                            value: infos[i].enabled,
                            onChanged: (val) async {
                              if (infos[i].id == JamendoSource.sourceId &&
                                  val &&
                                  deps.registry.jamendoClientId.isEmpty) {
                                await _editJamendoClientId();
                                return;
                              }
                              if (infos[i].id == KugouSource.sourceId &&
                                  val &&
                                  deps.registry.kugouApiUrl.isEmpty) {
                                await _editKugouApiUrl();
                                return;
                              }
                              await deps.registry
                                  .setSourceEnabled(infos[i].id, val);
                            },
                          ),
                          if (infos[i].id == JamendoSource.sourceId)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 12, 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      deps.registry.jamendoClientId.isEmpty
                                          ? '未配置 Client ID'
                                          : '已配置: ${deps.registry.jamendoClientId}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: secondaryText,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _editJamendoClientId,
                                    child: Text(
                                      '设置',
                                      style: TextStyle(color: crimson),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (infos[i].id == KugouSource.sourceId)
                            ListTile(
                              title: Text(
                                deps.registry.kugouApiUrl.isEmpty
                                    ? '设置酷狗 API 地址'
                                    : deps.registry.kugouApiUrl,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: secondaryText,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: TextButton(
                                onPressed: _editKugouApiUrl,
                                child: Text(
                                  '设置',
                                  style: TextStyle(color: crimson),
                                ),
                              ),
                            ),
                          if (i < infos.length - 1)
                            Divider(
                              height: 0.5,
                              thickness: 0.5,
                              indent: 16,
                              color: separatorColor,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 16, 6),
                    child: Text(
                      '外观与本地数据',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: secondaryText,
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: groupSurface,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(Icons.brightness_6_rounded, color: crimson),
                          title: const Text('界面外观'),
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
                            selected: {
                              deps.theme.themeMode == ThemeMode.light
                                  ? ThemeMode.light
                                  : ThemeMode.dark,
                            },
                            onSelectionChanged: (set) {
                              deps.theme.setThemeMode(set.first);
                            },
                          ),
                        ),
                        Divider(
                          height: 0.5,
                          thickness: 0.5,
                          indent: 54,
                          color: separatorColor,
                        ),
                        ListTile(
                          leading: Icon(
                            Icons.cleaning_services_rounded,
                            color: crimson,
                          ),
                          title: const Text('清空搜索历史'),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: secondaryText,
                          ),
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
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 155),
                    child: Text(
                      '内置音源由手机直连，可选的酷狗音源使用你配置的 API。离线下载取决于音源授权。',
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: secondaryText,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
