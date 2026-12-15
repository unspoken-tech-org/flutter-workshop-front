import 'package:flutter/material.dart';
import 'package:flutter_workshop_front/core/design/ws_colors.dart';

class EmptyListWidget extends StatelessWidget {
  final String message;
  final String imagePath;
  final double imageWidth;
  final double imageHeight;

  const EmptyListWidget({
    super.key,
    required this.message,
    this.imagePath = 'assets/images/not_found.png',
    this.imageWidth = 200,
    this.imageHeight = 200,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(imagePath, width: imageWidth, height: imageHeight),
              const SizedBox(height: 24),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: WsColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
