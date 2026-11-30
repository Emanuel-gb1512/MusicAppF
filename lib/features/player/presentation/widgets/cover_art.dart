// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// La portada de una canción. Si no hay dirección, o la imagen no carga, muestra
/// un fondo con una nota musical.
class CoverArt extends StatelessWidget {
  const CoverArt({
    super.key,
    required this.url,
    this.borderRadius = 12,
    this.iconSize = 32,
  });

  final String? url;
  final double borderRadius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final address = url;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: address == null || address.isEmpty
          ? _placeholder(context)
          : Image.network(
              address,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (context, error, stackTrace) => _placeholder(context),
              loadingBuilder: (context, child, progress) =>
                  progress == null ? child : _placeholder(context),
            ),
    );
  }

  Widget _placeholder(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primaryContainer, scheme.surfaceContainerHighest],
        ),
      ),
      child: Center(
        child: Icon(Icons.music_note, size: iconSize, color: scheme.onPrimaryContainer),
      ),
    );
  }
}