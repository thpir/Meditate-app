import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:meditate_app/data/repositories/user_preferences.dart';
import 'package:meditate_app/domain/models/avatar.dart';
import 'package:meditate_app/ui/pick_avatar/view_model/pick_avatar_view_model.dart';
import 'package:provider/provider.dart';
import 'package:zen_ui/zen_ui.dart';

class PickAvatarScreen extends StatelessWidget {
  static const routeName = '/pick-avatar';
  const PickAvatarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userPrefs = Provider.of<UserPreferences>(context, listen: false);

    return ChangeNotifierProvider(
      create: (_) => PickAvatarViewModel(userPrefs),
      child: const Scaffold(
        appBar: ZenAppBar(title: 'Pick an avatar'),
        body: AvatarListView(),
      ),
    );
  }
}

class AvatarListView extends StatelessWidget {
  /// The largest avatar in the grid.
  static const double _maxAvatarSize = 160;

  const AvatarListView({super.key});

  @override
  Widget build(BuildContext context) {
    final avatarSize = min(
      MediaQuery.sizeOf(context).width * 0.4,
      _maxAvatarSize,
    );
    final padding = MediaQuery.paddingOf(context);
    final selected = context.watch<PickAvatarViewModel>().selectedAvatar;
    return SingleChildScrollView(
      child: Padding(
        padding: EdgeInsets.only(
          top: ZenSpacing.listScreenPadding + padding.top,
          bottom: ZenSpacing.listScreenPadding + padding.bottom,
        ),
        child: Center(
          child: Wrap(
            spacing: ZenSpacing.s20,
            runSpacing: ZenSpacing.s20,
            children: [
              for (final Avatar avatar in Avatar.values)
                ZenAvatar(
                  size: avatarSize,
                  image: AssetImage(avatar.imagePath),
                  selected: avatar.id == selected.id,
                  semanticLabel: avatar.name,
                  onTap:
                      () =>
                          context.read<PickAvatarViewModel>().selectedAvatar =
                              avatar,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
