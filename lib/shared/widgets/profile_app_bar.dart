import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';
import '../theme/app_fonts.dart';
import 'pressable.dart';
import '../../l10n/app_localizations.dart';

class ProfileAppBar extends StatelessWidget {
  final String displayName;
  final VoidCallback onProfileTap;

  /// Optional action rendered at the trailing edge of the bar (e.g. an
  /// explore/search button). Null on tabs that don't need one.
  final Widget? trailing;

  const ProfileAppBar({
    super.key,
    required this.displayName,
    required this.onProfileTap,
    this.trailing,
  });

  String get _initials {
    final parts = displayName
        .trim()
        .split(' ')
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      backgroundColor: context.colors.appBarBackground,
      expandedHeight: kToolbarHeight,
      collapsedHeight: kToolbarHeight,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: context.colors.amberBorder),
      ),
      flexibleSpace: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Center(
            child: Row(
              children: [
                Pressable(
                  key: const Key('profileAvatarBtn'),
                  onTap: onProfileTap,
                  label: AppStrings.of(context).profileTitle,
                  minTarget: true,
                  child: _ProfileAvatar(initials: _initials),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    displayName.toUpperCase(),
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.newsreader(
                      color: context.colors.primary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      fontStyle: FontStyle.italic,
                      letterSpacing: 4,
                    ).kr,
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  final String initials;

  const _ProfileAvatar({required this.initials});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: context.colors.primary.withAlpha(140),
          width: 1.5,
        ),
        color: context.colors.surfaceHigh,
      ),
      child: Center(
        child: Text(
          initials,
          textScaler: TextScaler.noScaling, // the circle does not grow
          style: GoogleFonts.newsreader(
            color: context.colors.primary.withAlpha(180),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ).kr,
        ),
      ),
    );
  }
}
