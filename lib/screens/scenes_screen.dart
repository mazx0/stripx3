import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_typography.dart';
import '../models/lighting_scene.dart';
import '../models/strip_state.dart';
import '../providers/strip_state_provider.dart';
import '../providers/scene_provider.dart';

class ScenesScreen extends ConsumerStatefulWidget {
  const ScenesScreen({super.key});

  @override
  ConsumerState<ScenesScreen> createState() => _ScenesScreenState();
}

class _ScenesScreenState extends ConsumerState<ScenesScreen> {
  static final _presets = [
    LightingScene.preset(
      'Deep focus',
      const Color(0xFF4F8CFF),
      StripMode.staticMode,
      brightness: 0.55,
    ),
    LightingScene.preset(
      'Soft evening',
      const Color(0xFFFFB454),
      StripMode.breathing,
      brightness: 0.32,
      speed: 28,
    ),
    LightingScene.preset(
      'Color flow',
      const Color(0xFF8B72F8),
      StripMode.wave,
      brightness: 0.72,
      speed: 58,
    ),
    LightingScene.preset(
      'Audio pulse',
      const Color(0xFF20B8E8),
      StripMode.audio,
      brightness: 0.8,
      speed: 65,
    ),
  ];

  Future<void> _saveCurrent() async {
    final nameController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Save this scene'),
        content: TextField(
          controller: nameController,
          autofocus: true,
          maxLength: 32,
          decoration: const InputDecoration(
            hintText: 'For example, Movie night',
          ),
          onSubmitted: (value) => Navigator.pop(dialogContext, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, nameController.text.trim()),
            child: const Text('Save scene'),
          ),
        ],
      ),
    );
    nameController.dispose();
    if (name == null || name.isEmpty || !mounted) return;

    final scene = LightingScene(
      name: name,
      state: ref.read(stripStateProvider),
    );
    await ref.read(sceneProvider.notifier).edit(scene.toJson());
  }

  Future<void> _remove(LightingScene scene) => ref
      .read(sceneProvider.notifier)
      .edit({'name': scene.name, 'delete': true});

  void _apply(LightingScene scene) {
    ref.read(stripStateProvider.notifier).applyState(scene.state);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('${scene.name} applied')));
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(sceneProvider);
    final remote = ref.read(sceneProvider.notifier).remote;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 620;
          final columns = compact ? 1 : (constraints.maxWidth > 1000 ? 3 : 2);
          final cards = <Widget>[
            ..._presets.map((scene) => _sceneCard(scene, preset: true)),
            ...saved.map(
              (scene) => _sceneCard(scene, onDelete: () => _remove(scene)),
            ),
          ];
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              compact ? 16 : 32,
              28,
              compact ? 16 : 32,
              36,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1380),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Scenes',
                                style: AppTypography.titleLarge.copyWith(
                                  fontSize: compact ? 25 : 32,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'One tap to bring the room back to the way you like it.',
                                style: AppTypography.bodyMuted,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        FilledButton.icon(
                          onPressed: _saveCurrent,
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(compact ? 'Save' : 'Save current'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),
                    _sectionHeading('QUICK START', 'Curated starting points'),
                    const SizedBox(height: 12),
                    _grid(cards.take(_presets.length).toList(), columns),
                    if (saved.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      _sectionHeading(
                        remote ? 'HOST SCENES' : 'YOUR SCENES',
                        '${saved.length} saved',
                      ),
                      const SizedBox(height: 12),
                      _grid(cards.skip(_presets.length).toList(), columns),
                    ],
                    if (saved.isEmpty) ...[
                      const SizedBox(height: 28),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.bookmark_add_outlined,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Save your current lighting setup to create one.',
                                style: AppTypography.bodyMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _sectionHeading(String title, String subtitle) => Row(
    children: [
      Text(
        title,
        style: AppTypography.caption.copyWith(
          color: AppColors.textSecondary,
          letterSpacing: 1.1,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          subtitle,
          style: AppTypography.caption.copyWith(color: AppColors.textTertiary),
        ),
      ),
    ],
  );

  Widget _grid(List<Widget> cards, int columns) => GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: cards.length,
    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      mainAxisExtent: 148,
    ),
    itemBuilder: (context, index) => cards[index],
  );

  Widget _sceneCard(
    LightingScene scene, {
    bool preset = false,
    VoidCallback? onDelete,
  }) {
    final color = scene.state.primaryColor;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => _apply(scene),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withAlpha(42),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(scene.state.mode.icon, color: color, size: 19),
                  ),
                  const Spacer(),
                  if (onDelete != null)
                    IconButton(
                      onPressed: onDelete,
                      tooltip: 'Delete scene',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  if (preset)
                    const Icon(
                      Icons.arrow_outward,
                      size: 16,
                      color: AppColors.textTertiary,
                    ),
                ],
              ),
              const Spacer(),
              Text(
                scene.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleMedium,
              ),
              const SizedBox(height: 5),
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '${scene.state.mode.label}  ·  ${(scene.state.brightness * 100).round()}% brightness',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
