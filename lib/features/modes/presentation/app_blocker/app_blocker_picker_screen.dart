import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:willup/features/modes/presentation/app_blocker/app_blocker_controller.dart';
import 'package:willup/features/modes/domain/app_blocker_settings.dart';
import 'package:willup/features/modes/domain/blocked_target.dart';
import 'package:willup/shared/widgets/primary_button.dart';
import 'package:willup/shared/utils/snackbar_utils.dart';

class AppBlockerPickerArgs {
  const AppBlockerPickerArgs({
    required this.modeId,
    required this.modeName,
    required this.initial,
  });

  final String modeId;
  final String modeName;
  final AppBlockerSettings initial;
}

class AppBlockerPickerScreen extends ConsumerStatefulWidget {
  const AppBlockerPickerScreen({super.key, required this.args});

  final AppBlockerPickerArgs args;

  @override
  ConsumerState<AppBlockerPickerScreen> createState() =>
      _AppBlockerPickerScreenState();
}

class _AppBlockerPickerScreenState
    extends ConsumerState<AppBlockerPickerScreen> {
  late final AppBlockerControllerArgs _controllerArgs;
  late final TextEditingController _searchController;
  late final TextEditingController _websiteController;
  String? _websiteError;

  @override
  void initState() {
    super.initState();
    _controllerArgs = AppBlockerControllerArgs(
      modeId: widget.args.modeId,
      modeName: widget.args.modeName,
      initialSettings: widget.args.initial,
    );
    _searchController = TextEditingController()
      ..addListener(() {
        ref
            .read(appBlockerControllerProvider(_controllerArgs).notifier)
            .setSearchQuery(_searchController.text);
      });
    _websiteController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _websiteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = appBlockerControllerProvider(_controllerArgs);
    final state = ref.watch(provider);
    final controller = ref.read(provider.notifier);

    final query = state.searchQuery.trim().toLowerCase();

    final List<BlockedTarget> appTargets = _mergeTargets(
      state.availableApps
          .where((target) => target.type == BlockedTargetType.app)
          .toList(),
      state.selectedApps,
    );
    final List<BlockedTarget> websiteTargets = _mergeTargets(
      state.availableWebsites
          .where((target) => target.type == BlockedTargetType.website)
          .toList(),
      state.selectedWebsites,
    );

    final filteredApps = _applyQuery(appTargets, query);
    final filteredWebsites = _applyQuery(websiteTargets, query);
    final bool showAppSkeleton =
        state.availableApps.isEmpty &&
        state.selectedApps.isEmpty &&
        (state.isLoading || state.appsLoading);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(title: const Text('Blocklist')),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Search apps or websites',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            if (state.appsLoading || state.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: LinearProgressIndicator(),
              ),
            const SizedBox(height: 8),
            const TabBar(
              tabs: [
                Tab(text: 'Apps'),
                Tab(text: 'Webs'),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: TabBarView(
                children: [
                  _TargetListView(
                    targets: filteredApps,
                    selected: state.selectedApps,
                    emptyLabel:
                        'No apps match your search. Selected apps stay visible.',
                    leadingBuilder: (target) =>
                        _AppIcon(base64Icon: target.icon),
                    onChanged: (target, selected) =>
                        controller.setTargetSelected(target, selected),
                    isLoading: showAppSkeleton,
                  ),
                  _buildWebTab(
                    state: state,
                    controller: controller,
                    targets: filteredWebsites,
                  ),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (state.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      state.errorMessage!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                PrimaryButton(
                  label: 'Save',
                  onPressed: state.isSaving
                      ? null
                      : () => _handleSave(state, controller),
                  isLoading: state.isSaving,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWebTab({
    required AppBlockerState state,
    required AppBlockerController controller,
    required List<BlockedTarget> targets,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _websiteController,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  hintText: 'Add website',
                  prefixIcon: const Icon(Icons.language),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.check),
                    tooltip: 'Add',
                    onPressed: () => _submitWebsite(controller),
                  ),
                ),
                onSubmitted: (_) => _submitWebsite(controller),
              ),
              if (_websiteError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _websiteError!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _TargetListView(
            targets: targets,
            selected: state.selectedWebsites,
            emptyLabel: 'No websites match your search.',
            onChanged: (target, selected) =>
                controller.setTargetSelected(target, selected),
          ),
        ),
      ],
    );
  }

  void _submitWebsite(AppBlockerController controller) {
    final String rawValue = _websiteController.text.trim();
    if (rawValue.isEmpty) {
      setState(() {
        _websiteError = 'Enter a domain to add.';
      });
      return;
    }

    final String? normalized = _normalizeDomain(rawValue);
    if (normalized == null) {
      setState(() {
        _websiteError = 'Enter a valid domain (example.com).';
      });
      return;
    }

    final AppBlockerState state = ref.read(
      appBlockerControllerProvider(_controllerArgs),
    );
    final bool exists = state.availableWebsites.any(
      (BlockedTarget target) => target.id == normalized,
    );
    if (exists) {
      setState(() {
        _websiteError = 'This website is already in the list.';
      });
      return;
    }

    final String displayLabel = _deriveWebsiteLabel(rawValue, normalized);
    controller.addWebsite(normalized, label: displayLabel, select: false);
    setState(() {
      _websiteController.clear();
      _websiteError = null;
    });
    FocusScope.of(context).unfocus();
  }

  String _deriveWebsiteLabel(String input, String fallback) {
    final String trimmed = input.trim();
    if (trimmed.isEmpty) {
      return fallback;
    }
    final String sanitized = trimmed
        .replaceFirst(RegExp(r'^https?://', caseSensitive: false), '')
        .replaceFirst(RegExp(r'^www\.', caseSensitive: false), '');
    final int slashIndex = sanitized.indexOf('/');
    final String candidate = slashIndex == -1
        ? sanitized
        : sanitized.substring(0, slashIndex);
    return candidate.isEmpty ? fallback : candidate;
  }

  String? _normalizeDomain(String value) {
    String candidate = value.trim().toLowerCase();
    if (candidate.isEmpty) {
      return null;
    }

    candidate = candidate.replaceFirst(
      RegExp(r'^https?://', caseSensitive: false),
      '',
    );
    candidate = candidate.replaceFirst(
      RegExp(r'^www\.', caseSensitive: false),
      '',
    );

    final int slashIndex = candidate.indexOf('/');
    if (slashIndex != -1) {
      candidate = candidate.substring(0, slashIndex);
    }

    final int queryIndex = candidate.indexOf('?');
    if (queryIndex != -1) {
      candidate = candidate.substring(0, queryIndex);
    }

    final int fragmentIndex = candidate.indexOf('#');
    if (fragmentIndex != -1) {
      candidate = candidate.substring(0, fragmentIndex);
    }

    candidate = candidate.trim();
    if (candidate.isEmpty) {
      return null;
    }

    final RegExp domainPattern = RegExp(
      r'^(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,}$',
    );
    if (!domainPattern.hasMatch(candidate)) {
      return null;
    }
    return candidate;
  }

  Future<void> _handleSave(
    AppBlockerState state,
    AppBlockerController controller,
  ) async {
    if (state.settings.enabled && state.settings.blockedTargets.isEmpty) {
      showReplacingSnackBar(
        context,
        const SnackBar(
          content: Text('Add at least one app or website before saving.'),
        ),
      );
      return;
    }
    await controller.save();
    if (!mounted) {
      return;
    }
    Navigator.of(
      context,
    ).pop(ref.read(appBlockerControllerProvider(_controllerArgs)).settings);
  }

  List<BlockedTarget> _mergeTargets(
    List<BlockedTarget> available,
    List<BlockedTarget> selected,
  ) {
    final Map<String, BlockedTarget> merged = {
      for (final target in available) target.id: target,
    };
    for (final target in selected) {
      merged[target.id] = target;
    }
    return merged.values.toList();
  }

  List<BlockedTarget> _applyQuery(List<BlockedTarget> targets, String query) {
    if (query.isEmpty) {
      return targets;
    }
    return targets
        .where(
          (target) =>
              target.label.toLowerCase().contains(query) ||
              target.id.toLowerCase().contains(query),
        )
        .toList();
  }
}

class _TargetListView extends StatelessWidget {
  const _TargetListView({
    required this.targets,
    required this.selected,
    required this.onChanged,
    required this.emptyLabel,
    this.leadingBuilder,
    this.isLoading = false,
  });

  final List<BlockedTarget> targets;
  final List<BlockedTarget> selected;
  final void Function(BlockedTarget target, bool selected) onChanged;
  final String emptyLabel;
  final Widget Function(BlockedTarget target)? leadingBuilder;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const _TargetListSkeleton();
    }

    if (targets.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            emptyLabel,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      );
    }

    final Set<String> selectedIds = {for (final target in selected) target.id};

    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: targets.length,
      separatorBuilder: (BuildContext context, int _) =>
          const Divider(height: 1),
      itemBuilder: (BuildContext context, int index) {
        final BlockedTarget target = targets[index];
        final bool isSelected = selectedIds.contains(target.id);
        final Widget? leading = leadingBuilder?.call(target);

        return ListTile(
          leading: leading,
          title: Text(target.label),
          trailing: Checkbox(
            value: isSelected,
            onChanged: (bool? value) => onChanged(target, value ?? false),
          ),
          onTap: () => onChanged(target, !isSelected),
        );
      },
    );
  }
}

class _AppIcon extends StatelessWidget {
  const _AppIcon({this.base64Icon});

  final String? base64Icon;

  @override
  Widget build(BuildContext context) {
    if (base64Icon == null || base64Icon!.isEmpty) {
      return const CircleAvatar(child: Icon(Icons.apps));
    }
    try {
      final Uint8List bytes = base64Decode(base64Icon!);
      return CircleAvatar(backgroundImage: MemoryImage(bytes));
    } catch (_) {
      return const CircleAvatar(child: Icon(Icons.apps));
    }
  }
}

class _TargetListSkeleton extends StatelessWidget {
  const _TargetListSkeleton();

  @override
  Widget build(BuildContext context) {
    final Color base = Theme.of(
      context,
    ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.6);
    return ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: 6,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (BuildContext context, int index) {
        return ListTile(
          enabled: false,
          leading: CircleAvatar(backgroundColor: base),
          title: Container(
            height: 16,
            decoration: BoxDecoration(
              color: base,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
      },
    );
  }
}
