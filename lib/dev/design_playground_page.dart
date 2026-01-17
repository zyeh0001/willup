import 'package:flutter/material.dart';
import 'package:willup/app/theme/app_colors_new.dart';
import 'package:willup/app/theme/app_tokens.dart';

/// Design playground page for visual QA of all design system components.
///
/// This page showcases all variants of shared widgets, typography,
/// colors, and component states. Use this for:
/// - Validating design changes before migrating pages
/// - Testing light/dark mode parity
/// - Ensuring consistency across components
///
/// This page should only be accessible in debug/dev builds.
class DesignPlaygroundPage extends StatefulWidget {
  const DesignPlaygroundPage({super.key});

  @override
  State<DesignPlaygroundPage> createState() => _DesignPlaygroundPageState();
}

class _DesignPlaygroundPageState extends State<DesignPlaygroundPage> {
  bool _switchValue = false;
  bool _checkboxValue = false;
  int _selectedRadio = 0;
  double _sliderValue = 0.5;
  final _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Design Playground'),
        actions: [
          IconButton(
            icon: const Icon(Icons.dark_mode),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView(
        padding: AppTokens.paddingScreen,
        children: [
          _buildSection(
            'Typography',
            _buildTypographySection(theme),
          ),
          _buildSection(
            'Surfaces & Colors',
            _buildSurfacesSection(colorScheme),
          ),
          _buildSection(
            'Buttons',
            _buildButtonsSection(),
          ),
          _buildSection(
            'Inputs',
            _buildInputsSection(),
          ),
          _buildSection(
            'Cards & Panels',
            _buildCardsSection(),
          ),
          _buildSection(
            'Dialogs & Modals',
            _buildDialogsSection(context),
          ),
          _buildSection(
            'List Items',
            _buildListItemsSection(),
          ),
          _buildSection(
            'Chips & Badges',
            _buildChipsSection(),
          ),
          _buildSection(
            'Controls',
            _buildControlsSection(),
          ),
          _buildSection(
            'Progress Indicators',
            _buildProgressSection(),
          ),
          const SizedBox(height: AppTokens.s8),
        ],
      ),
    );
  }

  Widget _buildSection(String title, Widget content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: AppTokens.font2xl,
            fontWeight: FontWeight.w500,
            color: AppColorsNew.foreground,
          ),
        ),
        const SizedBox(height: AppTokens.s4),
        content,
        const SizedBox(height: AppTokens.s7),
        const Divider(),
        const SizedBox(height: AppTokens.s6),
      ],
    );
  }

  Widget _buildTypographySection(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Headlines
        _buildTypographyRow('headlineLarge', theme.textTheme.headlineLarge!),
        _buildTypographyRow('headlineMedium', theme.textTheme.headlineMedium!),
        _buildTypographyRow('headlineSmall', theme.textTheme.headlineSmall!),
        const SizedBox(height: AppTokens.s4),

        // Titles
        _buildTypographyRow('titleLarge', theme.textTheme.titleLarge!),
        _buildTypographyRow('titleMedium', theme.textTheme.titleMedium!),
        _buildTypographyRow('titleSmall', theme.textTheme.titleSmall!),
        const SizedBox(height: AppTokens.s4),

        // Body
        _buildTypographyRow('bodyLarge', theme.textTheme.bodyLarge!),
        _buildTypographyRow('bodyMedium', theme.textTheme.bodyMedium!),
        _buildTypographyRow('bodySmall', theme.textTheme.bodySmall!),
        const SizedBox(height: AppTokens.s4),

        // Labels
        _buildTypographyRow('labelLarge', theme.textTheme.labelLarge!),
        _buildTypographyRow('labelMedium', theme.textTheme.labelMedium!),
        _buildTypographyRow('labelSmall', theme.textTheme.labelSmall!),
      ],
    );
  }

  Widget _buildTypographyRow(String name, TextStyle style) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.s1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              name,
              style: const TextStyle(
                fontSize: AppTokens.fontSm,
                color: AppColorsNew.foregroundLighter,
              ),
            ),
          ),
          Expanded(
            child: Text(
              'The quick brown fox',
              style: style,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSurfacesSection(ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Background layers
        const Text(
          'Background Layers',
          style: TextStyle(
            fontSize: AppTokens.fontBase,
            fontWeight: FontWeight.w500,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Row(
          children: [
            _buildColorSwatch('bg', AppColorsNew.bg),
            _buildColorSwatch('surface75', AppColorsNew.surface75),
            _buildColorSwatch('surface100', AppColorsNew.surface100),
            _buildColorSwatch('surface200', AppColorsNew.surface200),
            _buildColorSwatch('surface300', AppColorsNew.surface300),
          ],
        ),
        const SizedBox(height: AppTokens.s4),

        // Text colors
        const Text(
          'Text Colors',
          style: TextStyle(
            fontSize: AppTokens.fontBase,
            fontWeight: FontWeight.w500,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Row(
          children: [
            _buildColorSwatch('foreground', AppColorsNew.foreground),
            _buildColorSwatch('foregroundLight', AppColorsNew.foregroundLight),
            _buildColorSwatch('foregroundLighter', AppColorsNew.foregroundLighter),
            _buildColorSwatch('foregroundMuted', AppColorsNew.foregroundMuted),
          ],
        ),
        const SizedBox(height: AppTokens.s4),

        // Border colors
        const Text(
          'Border Colors',
          style: TextStyle(
            fontSize: AppTokens.fontBase,
            fontWeight: FontWeight.w500,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Row(
          children: [
            _buildColorSwatch('borderMuted', AppColorsNew.borderMuted),
            _buildColorSwatch('borderDefault', AppColorsNew.borderDefault),
            _buildColorSwatch('borderStrong', AppColorsNew.borderStrong),
          ],
        ),
        const SizedBox(height: AppTokens.s4),

        // Brand colors
        const Text(
          'Brand Colors',
          style: TextStyle(
            fontSize: AppTokens.fontBase,
            fontWeight: FontWeight.w500,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Row(
          children: [
            _buildColorSwatch('brand', AppColorsNew.brand),
            _buildColorSwatch('brandTeal500', AppColorsNew.brandTeal500),
            _buildColorSwatch('brandTeal600', AppColorsNew.brandTeal600),
          ],
        ),
        const SizedBox(height: AppTokens.s4),

        // Semantic colors
        const Text(
          'Semantic Colors',
          style: TextStyle(
            fontSize: AppTokens.fontBase,
            fontWeight: FontWeight.w500,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Row(
          children: [
            _buildColorSwatch('success', AppColorsNew.success),
            _buildColorSwatch('warning', AppColorsNew.warning),
            _buildColorSwatch('destructive', AppColorsNew.destructive),
            _buildColorSwatch('info', AppColorsNew.info),
          ],
        ),
      ],
    );
  }

  Widget _buildColorSwatch(String name, Color color) {
    return Expanded(
      child: Column(
        children: [
          Container(
            height: 48,
            margin: const EdgeInsets.only(right: AppTokens.s1),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppTokens.rSm),
              border: Border.all(
                color: AppColorsNew.borderDefault,
                width: AppTokens.borderWidth,
              ),
            ),
          ),
          const SizedBox(height: AppTokens.s1),
          Text(
            name,
            style: const TextStyle(
              fontSize: 10,
              color: AppColorsNew.foregroundLighter,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildButtonsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Primary buttons
        const Text(
          'Primary (Elevated)',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Wrap(
          spacing: AppTokens.s2,
          runSpacing: AppTokens.s2,
          children: [
            ElevatedButton(
              onPressed: () {},
              child: const Text('Default'),
            ),
            ElevatedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.add, size: 18),
              label: const Text('With Icon'),
            ),
            const ElevatedButton(
              onPressed: null,
              child: Text('Disabled'),
            ),
            ElevatedButton(
              onPressed: () {},
              child: const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColorsNew.black,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.s4),

        // Secondary buttons
        const Text(
          'Secondary (Outlined)',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Wrap(
          spacing: AppTokens.s2,
          runSpacing: AppTokens.s2,
          children: [
            OutlinedButton(
              onPressed: () {},
              child: const Text('Default'),
            ),
            OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.edit, size: 18),
              label: const Text('With Icon'),
            ),
            const OutlinedButton(
              onPressed: null,
              child: Text('Disabled'),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.s4),

        // Text buttons
        const Text(
          'Tertiary (Text)',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Wrap(
          spacing: AppTokens.s2,
          runSpacing: AppTokens.s2,
          children: [
            TextButton(
              onPressed: () {},
              child: const Text('Default'),
            ),
            TextButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.close, size: 18),
              label: const Text('With Icon'),
            ),
            const TextButton(
              onPressed: null,
              child: Text('Disabled'),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.s4),

        // Destructive button
        const Text(
          'Destructive',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        ElevatedButton(
          onPressed: () {},
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColorsNew.destructive,
            foregroundColor: AppColorsNew.white,
          ),
          child: const Text('Delete'),
        ),
      ],
    );
  }

  Widget _buildInputsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Default input
        const Text(
          'Default',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        TextField(
          controller: _textController,
          decoration: const InputDecoration(
            hintText: 'Enter text...',
          ),
        ),
        const SizedBox(height: AppTokens.s4),

        // With label
        const Text(
          'With Label',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        const TextField(
          decoration: InputDecoration(
            labelText: 'Email',
            hintText: 'you@example.com',
          ),
        ),
        const SizedBox(height: AppTokens.s4),

        // With prefix/suffix icon
        const Text(
          'With Icons',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        const TextField(
          decoration: InputDecoration(
            hintText: 'Search...',
            prefixIcon: Icon(Icons.search),
            suffixIcon: Icon(Icons.clear),
          ),
        ),
        const SizedBox(height: AppTokens.s4),

        // Error state
        const Text(
          'Error State',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        const TextField(
          decoration: InputDecoration(
            hintText: 'Invalid input',
            errorText: 'This field is required',
          ),
        ),
        const SizedBox(height: AppTokens.s4),

        // Helper text
        const Text(
          'With Helper Text',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        const TextField(
          decoration: InputDecoration(
            hintText: 'Password',
            helperText: 'Must be at least 8 characters',
          ),
          obscureText: true,
        ),
      ],
    );
  }

  Widget _buildCardsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Default card
        const Text(
          'Default Card',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Card(
          child: Padding(
            padding: AppTokens.paddingCard,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Card Title',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppTokens.s2),
                Text(
                  'Card content goes here. This demonstrates the default card styling with proper padding and borders.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppTokens.s4),

        // Card with actions
        const Text(
          'Card with Actions',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: AppTokens.paddingCard,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Interactive Card',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppTokens.s2),
                    Text(
                      'This card has action buttons at the bottom.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(AppTokens.s2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {},
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: AppTokens.s2),
                    ElevatedButton(
                      onPressed: () {},
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.s4),

        // Nested surfaces
        const Text(
          'Nested Surfaces (Layering)',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Container(
          padding: AppTokens.paddingCard,
          decoration: BoxDecoration(
            color: AppColorsNew.surface75,
            borderRadius: AppTokens.radiusCard,
            border: Border.all(color: AppColorsNew.borderDefault),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Outer Surface (surface75)',
                style: TextStyle(color: AppColorsNew.foreground),
              ),
              const SizedBox(height: AppTokens.s3),
              Container(
                padding: AppTokens.paddingCard,
                decoration: BoxDecoration(
                  color: AppColorsNew.surface100,
                  borderRadius: AppTokens.radiusCard,
                  border: Border.all(color: AppColorsNew.borderDefault),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Inner Surface (surface100)',
                      style: TextStyle(color: AppColorsNew.foreground),
                    ),
                    const SizedBox(height: AppTokens.s3),
                    Container(
                      padding: const EdgeInsets.all(AppTokens.s3),
                      decoration: BoxDecoration(
                        color: AppColorsNew.surface200,
                        borderRadius: AppTokens.radiusButton,
                        border: Border.all(color: AppColorsNew.borderDefault),
                      ),
                      child: const Text(
                        'Deepest Surface (surface200)',
                        style: TextStyle(color: AppColorsNew.foreground),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDialogsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: AppTokens.s2,
          runSpacing: AppTokens.s2,
          children: [
            OutlinedButton(
              onPressed: () => _showAlertDialog(context),
              child: const Text('Alert Dialog'),
            ),
            OutlinedButton(
              onPressed: () => _showConfirmDialog(context),
              child: const Text('Confirm Dialog'),
            ),
            OutlinedButton(
              onPressed: () => _showBottomSheet(context),
              child: const Text('Bottom Sheet'),
            ),
          ],
        ),
      ],
    );
  }

  void _showAlertDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Alert Title'),
        content: const Text(
          'This is an alert dialog with a single action button.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showConfirmDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Item?'),
        content: const Text(
          'This action cannot be undone. Are you sure you want to continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColorsNew.destructive,
              foregroundColor: AppColorsNew.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showBottomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: AppTokens.paddingCard,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bottom Sheet',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppTokens.s3),
            Text(
              'This is a modal bottom sheet with drag handle and custom content.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppTokens.s4),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ),
            const SizedBox(height: AppTokens.s4),
          ],
        ),
      ),
    );
  }

  Widget _buildListItemsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Default list tile
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.alarm),
                title: const Text('Default List Item'),
                subtitle: const Text('With subtitle text'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {},
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.notifications),
                title: const Text('Another Item'),
                subtitle: const Text('More details here'),
                trailing: Switch(
                  value: _switchValue,
                  onChanged: (v) => setState(() => _switchValue = v),
                ),
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(Icons.settings),
                title: Text('Selected Item'),
                subtitle: Text('This item is selected'),
                trailing: Icon(Icons.check, color: AppColorsNew.brand),
                selected: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChipsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Status badges
        const Text(
          'Status Badges',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Wrap(
          spacing: AppTokens.s2,
          runSpacing: AppTokens.s2,
          children: [
            _buildBadge('Neutral', AppColorsNew.foregroundLight),
            _buildBadge('Success', AppColorsNew.success),
            _buildBadge('Warning', AppColorsNew.warning),
            _buildBadge('Error', AppColorsNew.destructive),
            _buildBadge('Info', AppColorsNew.info),
            _buildBadge('Brand', AppColorsNew.brand),
          ],
        ),
        const SizedBox(height: AppTokens.s4),

        // Chips
        const Text(
          'Chips',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Wrap(
          spacing: AppTokens.s2,
          runSpacing: AppTokens.s2,
          children: [
            const Chip(label: Text('Default')),
            Chip(
              label: const Text('With Avatar'),
              avatar: CircleAvatar(
                backgroundColor: AppColorsNew.brand,
                child: const Text('A', style: TextStyle(fontSize: 12)),
              ),
            ),
            Chip(
              label: const Text('Deletable'),
              onDeleted: () {},
            ),
            const FilterChip(
              label: Text('Filter'),
              selected: true,
              onSelected: null,
            ),
            ActionChip(
              label: const Text('Action'),
              onPressed: () {},
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.s3,
        vertical: AppTokens.s1,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppTokens.rFull),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: AppTokens.borderWidth,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: AppTokens.fontSm,
          fontWeight: FontWeight.w500,
          color: color,
        ),
      ),
    );
  }

  Widget _buildControlsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Switch
        const Text(
          'Switch',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Row(
          children: [
            Switch(
              value: _switchValue,
              onChanged: (v) => setState(() => _switchValue = v),
            ),
            const SizedBox(width: AppTokens.s4),
            const Switch(value: true, onChanged: null),
            const SizedBox(width: AppTokens.s4),
            const Switch(value: false, onChanged: null),
          ],
        ),
        const SizedBox(height: AppTokens.s4),

        // Checkbox
        const Text(
          'Checkbox',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Row(
          children: [
            Checkbox(
              value: _checkboxValue,
              onChanged: (v) => setState(() => _checkboxValue = v ?? false),
            ),
            const SizedBox(width: AppTokens.s4),
            const Checkbox(value: true, onChanged: null),
            const SizedBox(width: AppTokens.s4),
            const Checkbox(value: false, onChanged: null),
          ],
        ),
        const SizedBox(height: AppTokens.s4),

        // Radio
        const Text(
          'Radio',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        RadioGroup<int>(
          groupValue: _selectedRadio,
          onChanged: (v) => setState(() => _selectedRadio = v ?? 0),
          child: Row(
            children: [
              Radio<int>(value: 0),
              Radio<int>(value: 1),
              Radio<int>(value: 2),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.s4),

        // Slider
        const Text(
          'Slider',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        Slider(
          value: _sliderValue,
          onChanged: (v) => setState(() => _sliderValue = v),
        ),
      ],
    );
  }

  Widget _buildProgressSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Linear progress
        const Text(
          'Linear Progress',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        const LinearProgressIndicator(value: 0.6),
        const SizedBox(height: AppTokens.s3),
        const LinearProgressIndicator(),
        const SizedBox(height: AppTokens.s4),

        // Circular progress
        const Text(
          'Circular Progress',
          style: TextStyle(
            fontSize: AppTokens.fontSm,
            color: AppColorsNew.foregroundLight,
          ),
        ),
        const SizedBox(height: AppTokens.s2),
        const Row(
          children: [
            CircularProgressIndicator(value: 0.7),
            SizedBox(width: AppTokens.s4),
            CircularProgressIndicator(),
            SizedBox(width: AppTokens.s4),
            SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        ),
      ],
    );
  }
}
