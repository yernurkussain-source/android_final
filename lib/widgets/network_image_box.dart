import 'package:flutter/material.dart';

/// Network image with a loading spinner and a fallback icon.
class NetworkImageBox extends StatelessWidget {
  const NetworkImageBox({super.key, required this.url, this.fit = BoxFit.cover});

  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;

    if (url.isEmpty) return _fallback(color);

    return ColoredBox(
      color: color,
      child: Image.network(
        url,
        fit: fit,
        loadingBuilder: (context, child, progress) => progress == null
            ? child
            : const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
        errorBuilder: (_, _, _) => _fallback(color),
      ),
    );
  }

  Widget _fallback(Color color) => ColoredBox(
        color: color,
        child: const Center(child: Icon(Icons.image_not_supported_outlined)),
      );
}
