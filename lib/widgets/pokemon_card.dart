import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import '../models/pokemon.dart';

/// Card แสดง Pokémon พร้อม staggered animation
/// รับ Animation<double> จาก parent เพื่อควบคุม slide-in + fade-in
class PokemonCard extends StatelessWidget {
  final Pokemon pokemon;
  final Animation<double> animation;
  final VoidCallback onTap;
  final Animation<double>? imageAnimation;
  final Offset? dragOffset;
  final int? imageIndex;
  final GestureDragStartCallback? onImagePanStart;
  final GestureDragUpdateCallback? onImagePanUpdate;
  final GestureDragEndCallback? onImagePanEnd;

  const PokemonCard({
    super.key,
    required this.pokemon,
    required this.animation,
    required this.onTap,
    this.imageAnimation,
    this.dragOffset,
    this.imageIndex,
    this.onImagePanStart,
    this.onImagePanUpdate,
    this.onImagePanEnd,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, 50 * (1 - animation.value)),
          child: Opacity(
            opacity: animation.value,
            child: child,
          ),
        );
      },
      child: _buildCard(context),
    );
  }

  Widget _buildCard(BuildContext context) {
    final primaryColor = Pokemon.typeColor(pokemon.types.first);

    return GestureDetector(
      onTap: onTap,
        child: Container(
        decoration: BoxDecoration(
          color: primaryColor.withAlpha((0.15 * 255).round()),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: primaryColor.withAlpha((0.3 * 255).round())),
        ),
        child: Stack(
          children: [
            // Background Pokéball watermark
            Positioned(
              bottom: -15,
              right: -15,
              child: Icon(
                Icons.catching_pokemon,
                size: 80,
                color: primaryColor.withAlpha((0.08 * 255).round()),
              ),
            ),
            // Content
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ID
                  Text(
                    '#${pokemon.id.toString().padLeft(3, '0')}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: primaryColor.withAlpha((0.6 * 255).round()),
                    ),
                  ),
                  // Name
                  Text(
                    pokemon.name[0].toUpperCase() + pokemon.name.substring(1),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  // Type badges
                  Wrap(
                    spacing: 4,
                    children: pokemon.types.map((type) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Pokemon.typeColor(type),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          type,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const Spacer(),
                  // Hero image with optional drag handling
                  Center(
                    child: GestureDetector(
                      onPanStart: onImagePanStart,
                      onPanUpdate: onImagePanUpdate,
                      onPanEnd: onImagePanEnd,
                      child: Hero(
                        tag: 'pokemon-${pokemon.id}',
                        child: imageAnimation == null
                            ? CachedNetworkImage(
                                imageUrl: pokemon.imageUrl,
                                height: 90,
                                width: 90,
                                fit: BoxFit.contain,
                                placeholder: (context, url) => const SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                                errorWidget: (context, url, error) =>
                                    const Icon(Icons.catching_pokemon, size: 60),
                              )
                            : AnimatedBuilder(
                                animation: imageAnimation!,
                                builder: (context, child) {
                                  final angle = imageAnimation!.value;  // Full 360° rotation
                                  final bob = math.sin(imageAnimation!.value) * 6.0;
                                  final dragDy = dragOffset?.dy ?? 0.0;
                                  return Transform(
                                    transform: Matrix4.translationValues(0.0, bob + dragDy, 0.0)
                                      ..rotateY(angle),
                                    alignment: Alignment.center,
                                    child: child,
                                  );
                                },
                                child: CachedNetworkImage(
                                  imageUrl: pokemon.imageUrl,
                                  height: 90,
                                  width: 90,
                                  fit: BoxFit.contain,
                                  placeholder: (context, url) => const SizedBox(
                                    width: 40,
                                    height: 40,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      const Icon(Icons.catching_pokemon, size: 60),
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
