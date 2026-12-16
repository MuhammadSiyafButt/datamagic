import 'package:flutter/material.dart';
import 'package:datamagic_lite/theme/app_style.dart';

/// Round outlined icon button used in app bars and headers.
class AppIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;

  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: const CircleBorder(side: BorderSide(color: kBorderColor)),
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 20, color: kTextPrimaryColor),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

/// A consistent AppBar used on every screen.
///
/// [title] is the text shown next to the back button.
/// [showBack] adds a back button (false on the first screen).
/// [actions] are optional extra buttons on the right.
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool showBack;
  final List<Widget>? actions;

  const CustomAppBar({
    super.key,
    required this.title,
    this.showBack = true,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 8);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: kToolbarHeight + 8,
      centerTitle: false,
      leadingWidth: showBack ? 66 : 0,
      titleSpacing: showBack ? 4 : 20,
      leading: showBack
          ? Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 20),
                child: AppIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  tooltip: 'Back',
                  onPressed: () => Navigator.maybePop(context),
                ),
              ),
            )
          : null,
      title: Text(
        title,
        style: kTitleStyle.copyWith(fontSize: 19, fontWeight: FontWeight.w700),
      ),
      actions: [...?actions, const SizedBox(width: 20)],
    );
  }
}
