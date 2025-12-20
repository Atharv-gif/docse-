import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:math';
import '../theme/colors.dart';
import '../widgets/animated_gradient_background.dart';

import '../widgets/horizontal_scroll_card.dart';
import '../widgets/feature_card.dart';
import 'health_chat_screen.dart';
import '../services/database_helper.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  late String _randomMessage;
  String _userName = "User";

  final List<String> _healthMessages = [
    "How are you feeling today?",
    "Let's chat about your health!",
    "Are you hydrated enough?",
    "Don't forget to take a break!",
    "Time for a quick stretch?",
    "How's your energy level?",
    "Remember to eat your greens!",
    "Did you sleep well last night?",
  ];

  @override
  void initState() {
    super.initState();
    _randomMessage = _healthMessages[Random().nextInt(_healthMessages.length)];
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    final name = await DatabaseHelper.instance.getUserName();
    if (name != null && name.isNotEmpty) {
      if (mounted) {
        setState(() {
          _userName = name;
        });
      }
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return "Good Morning";
    } else if (hour < 17) {
      return "Good Afternoon";
    } else {
      return "Good Evening";
    }
  }

  void _scrollLeft() {
    _scrollController.animateTo(
      _scrollController.offset - 280,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _scrollRight() {
    _scrollController.animateTo(
      _scrollController.offset + 280,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  bool get _showNavButtons {
    final platform = Theme.of(context).platform;
    return platform == TargetPlatform.windows ||
        platform == TargetPlatform.linux ||
        platform == TargetPlatform.macOS;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Hero Image Layer
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 350,
            child: Image.network(
              'https://images.unsplash.com/photo-1505751172876-fa1923c5c528?q=80&w=3270&auto=format&fit=crop',
              fit: BoxFit.cover,
            ),
          ),

          // Content Layer
          Positioned.fill(
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // Transparent spacer to show the image
                SliverToBoxAdapter(child: SizedBox(height: 280)),

                // The Sliding Card
                SliverToBoxAdapter(
                  child: Container(
                    decoration: BoxDecoration(
                      // color: Theme.of(context).scaffoldBackgroundColor, // Removed for gradient
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, -5),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      child: AnimatedGradientBackground(
                        isDarkTheme:
                            Theme.of(context).brightness == Brightness.dark,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 12),
                            // Drag Handle (Optional visual cue)
                            Center(
                              child: Container(
                                width: 40,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: Colors.grey.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),

                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "${_getGreeting()}, $_userName",
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineLarge
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          fontFamily:
                                              GoogleFonts.poppins().fontFamily,
                                        ),
                                  ).animate().fadeIn().slideX(),
                                  const SizedBox(height: 8),
                                  Text(
                                    _randomMessage,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: Theme.of(context)
                                              .textTheme
                                              .bodyMedium
                                              ?.color
                                              ?.withOpacity(0.7),
                                          fontFamily:
                                              GoogleFonts.inter().fontFamily,
                                        ),
                                  ).animate().fadeIn().slideX(delay: 100.ms),
                                ],
                              ),
                            ),

                            const SizedBox(height: 32),

                            // Horizontal Scroll Section
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  height: 220,
                                  child: ListView(
                                    controller: _scrollController,
                                    scrollDirection: Axis.horizontal,
                                    physics: const BouncingScrollPhysics(),
                                    clipBehavior: Clip.none,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 24,
                                    ),
                                    children: [
                                      HorizontalScrollCard(
                                        title: "Symptom Analysis",
                                        subtitle: "Check your symptoms with AI",
                                        color: AppColors.symptomAnalysis,
                                        icon: Icons.analytics_rounded,
                                        onTap: () {},
                                      ),
                                      const SizedBox(width: 16),
                                      HorizontalScrollCard(
                                        title: "Health Chat",
                                        subtitle: "Chat with a health expert",
                                        color: AppColors.healthChat,
                                        icon: Icons.chat_bubble_rounded,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  const HealthChatScreen(),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                                if (_showNavButtons) ...[
                                  Positioned(
                                    left: 12,
                                    child: IconButton(
                                      onPressed: _scrollLeft,
                                      icon: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).cardColor,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(
                                                0.1,
                                              ),
                                              blurRadius: 8,
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          Icons.arrow_back_ios_rounded,
                                          size: 16,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    right: 12,
                                    child: IconButton(
                                      onPressed: _scrollRight,
                                      icon: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context).cardColor,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withOpacity(
                                                0.1,
                                              ),
                                              blurRadius: 8,
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 16,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ).animate().fadeIn().slideY(
                              begin: 0.2,
                              delay: 200.ms,
                            ),

                            const SizedBox(height: 32),

                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: Text(
                                "Features",
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontFamily:
                                          GoogleFonts.poppins().fontFamily,
                                    ),
                              ).animate().fadeIn(delay: 300.ms),
                            ),
                            const SizedBox(height: 16),

                            // Features Grid
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final crossAxisCount =
                                      constraints.maxWidth > 600 ? 4 : 2;
                                  return GridView.count(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    crossAxisCount: crossAxisCount,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: 1.3,
                                    children: [
                                      FeatureCard(
                                        title: "Diet Plan",
                                        color:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? AppColors.diet
                                            : AppColors.dietLight,
                                        icon: Icons.restaurant_menu_rounded,
                                        onTap: () {},
                                      ),
                                      FeatureCard(
                                        title: "Health Tips",
                                        color:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? AppColors.tips
                                            : AppColors.tipsLight,
                                        icon: Icons.lightbulb_rounded,
                                        onTap: () {},
                                      ),
                                      FeatureCard(
                                        title: "Exercise",
                                        color:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? AppColors.exercise
                                            : AppColors.exerciseLight,
                                        icon: Icons.fitness_center_rounded,
                                        onTap: () {},
                                      ),
                                    ],
                                  );
                                },
                              ).animate().fadeIn().scale(delay: 400.ms),
                            ),

                            const SizedBox(height: 120), // Bottom padding
                          ],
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
    );
  }
}
