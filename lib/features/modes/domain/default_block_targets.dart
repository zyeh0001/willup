import 'blocked_target.dart';

List<BlockedTarget> defaultWebsiteTargets() {
  const List<Map<String, String>> websites = <Map<String, String>>[
    {'id': 'facebook.com', 'label': 'Facebook'},
    {'id': 'instagram.com', 'label': 'Instagram'},
    {'id': 'twitter.com', 'label': 'Twitter / X'},
    {'id': 'youtube.com', 'label': 'YouTube'},
    {'id': 'tiktok.com', 'label': 'TikTok'},
    {'id': 'reddit.com', 'label': 'Reddit'},
  ];

  return websites
      .map(
        (Map<String, String> site) => BlockedTarget(
          id: site['id']!,
          type: BlockedTargetType.website,
          label: site['label']!,
          addedByUser: false,
        ),
      )
      .toList();
}
