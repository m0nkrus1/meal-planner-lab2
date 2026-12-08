import 'dart:io';

import 'package:flutter/material.dart';

/// A round avatar: the photo at [path], or a person icon when there is no
/// photo or the file is gone (deleted, app data cleared). Never an error.
class ProfilePhoto extends StatelessWidget {
  const ProfilePhoto({this.path, this.size = 96, this.onTap, super.key});

  final String? path;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final current = path;
    final file = current == null ? null : File(current);
    final image = file != null && file.existsSync() ? FileImage(file) : null;
    final avatar = CircleAvatar(
      radius: size / 2,
      backgroundImage: image,
      child: image == null ? Icon(Icons.person, size: size * 0.6) : null,
    );
    final tap = onTap;
    return Semantics(
      label: 'Фото профиля',
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: tap == null
            ? avatar
            : InkWell(
                customBorder: const CircleBorder(),
                onTap: tap,
                child: avatar,
              ),
      ),
    );
  }
}
