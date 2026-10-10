import 'dart:convert';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class AppImage extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final Widget? placeholder;
  final Widget? errorWidget;

  const AppImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.placeholder,
    this.errorWidget,
  });

  @override
  Widget build(BuildContext context) {
    Widget content;

    final imgUrl = url?.trim();

    if (imgUrl == null || imgUrl.isEmpty) {
      content = placeholder ?? _defaultPlaceholder();
    } else if (imgUrl.startsWith('data:image/')) {
      try {
        final commaIdx = imgUrl.indexOf(',');
        final base64Data = commaIdx != -1 ? imgUrl.substring(commaIdx + 1) : imgUrl;
        final bytes = base64Decode(base64Data);
        content = Image.memory(
          bytes,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => errorWidget ?? _defaultPlaceholder(),
        );
      } catch (e) {
        content = errorWidget ?? _defaultPlaceholder();
      }
    } else if (imgUrl.startsWith('http://') || imgUrl.startsWith('https://')) {
      content = CachedNetworkImage(
        imageUrl: imgUrl,
        width: width,
        height: height,
        fit: fit,
        placeholder: (_, __) => placeholder ?? _defaultPlaceholder(),
        errorWidget: (_, __, ___) => errorWidget ?? _defaultPlaceholder(),
      );
    } else if (File(imgUrl).existsSync()) {
      content = Image.file(
        File(imgUrl),
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => errorWidget ?? _defaultPlaceholder(),
      );
    } else {
      content = placeholder ?? _defaultPlaceholder();
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: content,
      );
    }
    return content;
  }

  Widget _defaultPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: const Color(0xFF131824),
      child: const Center(
        child: Icon(
          Icons.image_outlined,
          color: Colors.white24,
          size: 28,
        ),
      ),
    );
  }
}

class AppAvatar extends StatelessWidget {
  final String? photoUrl;
  final String name;
  final double radius;
  final VoidCallback? onTap;

  const AppAvatar({
    super.key,
    required this.photoUrl,
    required this.name,
    this.radius = 24,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'U';

    final avatar = Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppTheme.voltLime, width: 2),
        color: const Color(0xFF131824),
      ),
      child: ClipOval(
        child: AppImage(
          url: photoUrl,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          placeholder: Center(
            child: Text(
              initial,
              style: TextStyle(
                color: AppTheme.voltLime,
                fontSize: radius * 0.9,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          errorWidget: Center(
            child: Text(
              initial,
              style: TextStyle(
                color: AppTheme.voltLime,
                fontSize: radius * 0.9,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ),
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: avatar);
    }
    return avatar;
  }
}
