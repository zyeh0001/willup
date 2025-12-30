class AppBlockerPermissionStep {
  const AppBlockerPermissionStep({
    required this.key,
    required this.title,
    required this.description,
    this.optional = false,
  });

  final String key;
  final String title;
  final String description;
  final bool optional;
}

const List<AppBlockerPermissionStep>
defaultAppBlockerPermissionSteps = <AppBlockerPermissionStep>[
  AppBlockerPermissionStep(
    key: 'usage',
    title: 'Usage access',
    description:
        'Allow WillUp to detect which apps are active so it can block distractions.',
  ),
  AppBlockerPermissionStep(
    key: 'notification',
    title: 'Notification listener',
    description:
        'Enable notification access so WillUp can detect browser navigation and system events.',
  ),
  AppBlockerPermissionStep(
    key: 'accessibility',
    title: 'Accessibility service',
    description:
        'Turn on the accessibility service so WillUp can intercept launches, including split-screen and pop-up windows.',
  ),
];
