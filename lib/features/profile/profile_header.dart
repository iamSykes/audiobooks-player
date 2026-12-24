import 'dart:async';

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/session.dart';
import '../../design/theme.dart';
import '../../design/widgets.dart';
import 'profile_pictures.dart';

/// The banner, the picture and the name.
class ProfileHeader extends StatefulWidget {
  const ProfileHeader(this.session, {super.key});
  final Session session;

  @override
  State<ProfileHeader> createState() => _ProfileHeaderState();
}

class _ProfileHeaderState extends State<ProfileHeader> {
  static const _size = 88.0;

  @override
  void initState() {
    super.initState();
    unawaited(widget.session.pictures.refresh());
  }

  @override
  void didUpdateWidget(ProfileHeader old) {
    super.didUpdateWidget(old);
    if (old.session != widget.session) {
      unawaited(widget.session.pictures.refresh());
    }
  }

  @override
  Widget build(BuildContext context) {
    final pictures = widget.session.pictures;
    return ListenableBuilder(
      listenable: pictures,
      builder: (context, _) {
        final banner = pictures.file(ProfilePicture.banner);
        return LayoutBuilder(
          builder: (context, box) {
            final height = (box.maxWidth / 4).clamp(120.0, 220.0);
            return Stack(
              children: [
                if (banner != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(Corner.card),
                    child: Image.file(
                      banner,
                      width: box.maxWidth,
                      height: height,
                      fit: BoxFit.cover,
                      cacheWidth: 1920,
                      gaplessPlayback: true,
                      excludeFromSemantics: true,
                      errorBuilder: (context, _, _) =>
                          ColoredBox(color: context.colors.fill),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.only(
                    top: banner == null ? 0 : height - _size / 2,
                    left: banner == null ? 0 : Space.s4,
                  ),
                  child: _person(context, pictures, low: banner != null),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _person(
    BuildContext context,
    ProfilePictures pictures, {
    required bool low,
  }) {
    final name = widget.session.account.username;
    final avatar = pictures.file(ProfilePicture.avatar);
    return Row(
      crossAxisAlignment: low
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.center,
      children: [
        Pressable(
          label: 'Change profile picture and banner',
          radius: Corner.pill,
          onPressed: _edit,
          child: Container(
            width: _size,
            height: _size,
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.colors.raised,
            ),
            foregroundDecoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: context.colors.canvas, width: 3),
            ),
            child: avatar == null
                ? Text(
                    name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                    textScaler: TextScaler.noScaling,
                    style: context.type.display,
                  )
                : Image.file(
                    avatar,
                    width: _size,
                    height: _size,
                    fit: BoxFit.cover,
                    cacheWidth: 352,
                    gaplessPlayback: true,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) =>
                        const Icon(Symbols.person_rounded, size: 40),
                  ),
          ),
        ),
        const SizedBox(width: Space.s3),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.type.title2,
          ),
        ),
        IconButton(
          tooltip: 'Edit profile',
          onPressed: _edit,
          icon: const Icon(Symbols.edit_rounded, size: 20),
        ),
      ],
    );
  }

  void _edit() => unawaited(
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.colors.raised,
      constraints: const BoxConstraints(maxWidth: 560),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _PicturesSheet(widget.session.pictures),
    ),
  );
}

class _PicturesSheet extends StatefulWidget {
  const _PicturesSheet(this.pictures);
  final ProfilePictures pictures;

  @override
  State<_PicturesSheet> createState() => _PicturesSheetState();
}

class _PicturesSheetState extends State<_PicturesSheet> {
  late final _fields = {
    for (final w in ProfilePicture.values)
      w: TextEditingController(text: widget.pictures.link(w)),
  };
  final _problems = <ProfilePicture, String>{};
  bool _saving = false;

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _problems.clear();
    });
    for (final MapEntry(key: which, value: field) in _fields.entries) {
      if (field.text.trim() == widget.pictures.link(which)) continue;
      final problem = await widget.pictures.set(which, field.text);
      if (problem != null) _problems[which] = problem;
    }
    if (!mounted) return;
    if (_problems.isEmpty) return Navigator.of(context).pop();
    setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final quiet = context.type.callout.copyWith(
      color: context.colors.textSecondary,
    );
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        Space.s6,
        Space.s6,
        Space.s6,
        Space.s6 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Profile picture and banner', style: context.type.title2),
          const SizedBox(height: Space.s1),
          Text(
            'Paste the web address of each picture. When the picture there '
            'changes, it changes here too. Your other devices get the same '
            'pictures.',
            style: quiet,
          ),
          const SizedBox(height: Space.s4),
          _field(context, ProfilePicture.avatar, 'Profile picture address'),
          const SizedBox(height: Space.s4),
          _field(context, ProfilePicture.banner, 'Banner address'),
          const SizedBox(height: Space.s5),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: Space.s2),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(_saving ? 'Getting pictures…' : 'Save'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _field(BuildContext context, ProfilePicture which, String label) =>
      TextField(
        key: Key('${which.name}-address'),
        controller: _fields[which],
        enabled: !_saving,
        keyboardType: TextInputType.url,
        autocorrect: false,
        style: context.type.body,
        decoration: InputDecoration(
          filled: true,
          fillColor: context.colors.fill,
          labelText: label,
          hintText: 'https://…',
          errorText: _problems[which],
          errorMaxLines: 3,
          suffixIcon: ListenableBuilder(
            listenable: _fields[which]!,
            builder: (context, _) => _fields[which]!.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    tooltip: 'Clear',
                    onPressed: _saving ? null : _fields[which]!.clear,
                    icon: const Icon(Symbols.close_rounded, size: 20),
                  ),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(Corner.control),
            borderSide: BorderSide.none,
          ),
        ),
      );
}
