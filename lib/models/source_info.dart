class SourceInfo {
  const SourceInfo({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.description,
    required this.accentColorValue,
    this.requiresConfig = false,
    this.enabled = true,
  });

  final String id;
  final String name;
  final String subtitle;
  final String description;
  final int accentColorValue;
  final bool requiresConfig;
  final bool enabled;

  SourceInfo copyWith({bool? enabled}) {
    return SourceInfo(
      id: id,
      name: name,
      subtitle: subtitle,
      description: description,
      accentColorValue: accentColorValue,
      requiresConfig: requiresConfig,
      enabled: enabled ?? this.enabled,
    );
  }
}
