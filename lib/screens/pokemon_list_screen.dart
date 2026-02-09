import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:math' as math;
import 'package:flutter/physics.dart';
import '../models/pokemon.dart';
import '../services/pokemon_service.dart';
import '../widgets/pokemon_card.dart';
import '../widgets/shimmer_loading.dart';
import '../widgets/pokeball_spinner.dart';
import '../routes/pokemon_route.dart';
import 'pokemon_detail_screen.dart';

/// หน้าหลักแสดงรายการ Pokémon
/// Animation ที่ใช้:
/// - Shimmer Loading (ขณะโหลดข้อมูล)
/// - Staggered Grid Entry (card ปรากฏทีละใบ)
/// - AnimatedSwitcher (สลับ Grid/List view)
/// - Hero (ไปหน้า Detail)
/// - Custom Page Transition (PokemonPageRoute)
class PokemonListScreen extends StatefulWidget {
  const PokemonListScreen({super.key});

  @override
  State<PokemonListScreen> createState() => _PokemonListScreenState();
}

class _PokemonListScreenState extends State<PokemonListScreen>
    with TickerProviderStateMixin {
  List<Pokemon> _pokemons = [];
  bool _isLoading = true;
  bool _isGridView = true;
  String? _errorMessage;
  late AnimationController _staggerController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // per-item drag offsets and spring controllers
  final Map<int, Offset> _dragOffsets = {};
  final Map<int, AnimationController> _springControllers = {};

  // hovered item index for mouse interactions (-1 = none)
  int _hoveredIndex = -1;

  @override
  void initState() {
    super.initState();
    _staggerController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();
    _pulseAnimation = Tween<double>(begin: 0, end: math.pi * 2).animate(_pulseController);
    _loadPokemons();
  }

  Future<void> _loadPokemons() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      final pokemons = await PokemonService.fetchPokemonList(limit: 20);
      if (!mounted) return;
      setState(() {
        _pokemons = pokemons;
        _isLoading = false;
      });
      _staggerController.forward(from: 0);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'ไม่สามารถโหลดข้อมูลได้\n$e';
      });
    }
  }

  void _navigateToDetail(Pokemon pokemon) {
    Navigator.push(
      context,
      PokemonPageRoute(
        page: PokemonDetailScreen(pokemon: pokemon),
      ),
    );
  }

  @override
  void dispose() {
    _staggerController.dispose();
    _pulseController.dispose();
    // dispose per-item spring controllers
    for (final c in _springControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.catching_pokemon, size: 28),
            SizedBox(width: 8),
            Text('Pokédex', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        centerTitle: true,
        actions: [
          // Toggle Grid/List ด้วย AnimatedSwitcher
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) {
              return RotationTransition(
                turns: Tween(begin: 0.5, end: 1.0).animate(animation),
                child: FadeTransition(opacity: animation, child: child),
              );
            },
            child: IconButton(
              key: ValueKey(_isGridView),
              icon: Icon(_isGridView ? Icons.view_list : Icons.grid_view),
              onPressed: () => setState(() => _isGridView = !_isGridView),
            ),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const ShimmerLoading();
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const PokeballSpinner(size: 60),
            const SizedBox(height: 24),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadPokemons,
              child: const Text('ลองใหม่'),
            ),
          ],
        ),
      );
    }

    // AnimatedSwitcher สลับระหว่าง Grid กับ List
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.05),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child:
          _isGridView
              ? _buildGrid(key: const ValueKey('grid'))
              : _buildList(key: const ValueKey('list')),
    );
  }

  Widget _buildGrid({Key? key}) {
    return GridView.builder(
      key: key,
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: _pokemons.length,
      itemBuilder: (context, index) {
        // Staggered animation: แต่ละ card เริ่ม animate ช้าลงตาม index
        final animation = Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(
            parent: _staggerController,
            curve: Interval(
              (index / _pokemons.length * 0.6).clamp(0.0, 1.0),
              ((index / _pokemons.length * 0.6) + 0.4).clamp(0.0, 1.0),
              curve: Curves.easeOutCubic,
            ),
          ),
        );
        // Wrap with hover + scale + drag handling
        final pokemon = _pokemons[index];
        return MouseRegion(
          onEnter: (_) => setState(() => _hoveredIndex = index),
          onExit: (_) => setState(() => _hoveredIndex = -1),
          child: AnimatedScale(
            scale: _hoveredIndex == index ? 1.04 : 1.0,
            duration: const Duration(milliseconds: 160),
            child: PokemonCard(
              pokemon: pokemon,
              animation: animation,
              imageAnimation: _pulseAnimation,
              dragOffset: _dragOffsets[index],
              onTap: () => _navigateToDetail(pokemon),
              onImagePanStart: (_) {
                final ctl = _springControllers[index];
                if (ctl != null && ctl.isAnimating) ctl.stop();
              },
              onImagePanUpdate: (details) {
                setState(() {
                  final prev = _dragOffsets[index]?.dy ?? 0.0;
                  _dragOffsets[index] = Offset(0, prev + details.delta.dy);
                });
              },
              onImagePanEnd: (details) {
                final velocity = details.velocity.pixelsPerSecond.dy;
                final from = _dragOffsets[index]?.dy ?? 0.0;
                // create or reuse controller
                final controller = _springControllers[index] ??
                    AnimationController(vsync: this, lowerBound: -2000, upperBound: 2000);
                _springControllers[index] = controller;
                controller.removeListener(() {});
                controller.addListener(() {
                  if (!mounted) return;
                  setState(() {
                    _dragOffsets[index] = Offset(0, controller.value);
                  });
                });
                final spring = SpringDescription(mass: 1, stiffness: 300, damping: 20);
                controller.value = from;
                controller.animateWith(SpringSimulation(spring, from, 0, velocity));
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildList({Key? key}) {
    // Use the same PokemonCard in a single-column list to get the same
    // image animation + drag behavior as the grid.
    return ListView.builder(
      key: key,
      padding: const EdgeInsets.all(16),
      itemCount: _pokemons.length,
      itemBuilder: (context, index) {
        final pokemon = _pokemons[index];
        final animation = Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(parent: _staggerController, curve: Interval(0, 1)),
        );
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          margin: const EdgeInsets.only(bottom: 8),
          child: MouseRegion(
            onEnter: (_) => setState(() => _hoveredIndex = index),
            onExit: (_) => setState(() => _hoveredIndex = -1),
            child: AnimatedScale(
              scale: _hoveredIndex == index ? 1.02 : 1.0,
              duration: const Duration(milliseconds: 140),
              child: PokemonCard(
                pokemon: pokemon,
                animation: animation,
                imageAnimation: _pulseAnimation,
                dragOffset: _dragOffsets[index],
                onTap: () => _navigateToDetail(pokemon),
                onImagePanStart: (_) {
                  final ctl = _springControllers[index];
                  if (ctl != null && ctl.isAnimating) ctl.stop();
                },
                onImagePanUpdate: (details) {
                  setState(() {
                    final prev = _dragOffsets[index]?.dy ?? 0.0;
                    _dragOffsets[index] = Offset(0, prev + details.delta.dy);
                  });
                },
                onImagePanEnd: (details) {
                  final velocity = details.velocity.pixelsPerSecond.dy;
                  final from = _dragOffsets[index]?.dy ?? 0.0;
                  final controller = _springControllers[index] ??
                      AnimationController(vsync: this, lowerBound: -2000, upperBound: 2000);
                  _springControllers[index] = controller;
                  controller.removeListener(() {});
                  controller.addListener(() {
                    if (!mounted) return;
                    setState(() {
                      _dragOffsets[index] = Offset(0, controller.value);
                    });
                  });
                  final spring = SpringDescription(mass: 1, stiffness: 300, damping: 20);
                  controller.value = from;
                  controller.animateWith(SpringSimulation(spring, from, 0, velocity));
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
