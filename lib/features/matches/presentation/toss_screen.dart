import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cricscore_flutter/core/theme/app_colors.dart';
import 'package:cricscore_flutter/features/matches/presentation/match_setup_state.dart';

class TossScreen extends ConsumerStatefulWidget {
  const TossScreen({super.key});

  @override
  ConsumerState<TossScreen> createState() => _TossScreenState();
}

class _TossScreenState extends ConsumerState<TossScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _flipAnim;

  String _winnerTeamId = '';
  String _electedTo = 'bat'; // 'bat' | 'bowl'
  bool _isFlipping = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _flipAnim = Tween<double>(begin: 0, end: math.pi * 6).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOutCubic),
    );

    final setup = ref.read(matchSetupProvider);
    _winnerTeamId = setup.tossWinnerTeamId.isNotEmpty
        ? setup.tossWinnerTeamId
        : setup.teamAId;
    _electedTo = setup.tossChoice;
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _flipCoin() {
    if (_isFlipping) return;
    setState(() => _isFlipping = true);
    _animController.forward(from: 0).then((_) {
      if (mounted) {
        final setup = ref.read(matchSetupProvider);
        final randomSide = math.Random().nextBool();
        setState(() {
          _winnerTeamId = randomSide ? setup.teamAId : setup.teamBId;
          _isFlipping = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final setup = ref.watch(matchSetupProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final winnerName = _winnerTeamId == setup.teamAId
        ? setup.teamAName
        : setup.teamBName;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Match Toss'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Text(
                'Coin Toss',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                'Flip the coin or manually record toss results',
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? AppColors.darkMutedForeground
                      : AppColors.lightMutedForeground,
                ),
              ),
              const SizedBox(height: 28),

              // Animated Coin
              GestureDetector(
                onTap: _flipCoin,
                child: AnimatedBuilder(
                  animation: _flipAnim,
                  builder: (context, child) {
                    final angle = _flipAnim.value;
                    return Transform(
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.002)
                        ..rotateY(angle),
                      alignment: Alignment.center,
                      child: child,
                    );
                  },
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFFD700).withValues(alpha: 0.3),
                          blurRadius: 16,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'FLIP',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _flipCoin,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Tap coin to flip randomly'),
              ),
              const SizedBox(height: 24),

              // Who won toss?
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Toss won by:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.darkMutedForeground
                        : AppColors.lightMutedForeground,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _SelectButton(
                      label: setup.teamAName,
                      isSelected: _winnerTeamId == setup.teamAId,
                      onTap: () => setState(() => _winnerTeamId = setup.teamAId),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SelectButton(
                      label: setup.teamBName,
                      isSelected: _winnerTeamId == setup.teamBId,
                      onTap: () => setState(() => _winnerTeamId = setup.teamBId),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Elected to?
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Elected to:',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.darkMutedForeground
                        : AppColors.lightMutedForeground,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _SelectButton(
                      label: 'Bat First',
                      icon: Icons.sports_cricket,
                      isSelected: _electedTo == 'bat',
                      onTap: () => setState(() => _electedTo = 'bat'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _SelectButton(
                      label: 'Bowl First',
                      icon: Icons.sports,
                      isSelected: _electedTo == 'bowl',
                      onTap: () => setState(() => _electedTo = 'bowl'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // Decision Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSecondary
                      : AppColors.lightSecondary,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark
                        ? AppColors.darkBorder
                        : AppColors.lightBorder,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: AppColors.lightPrimary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '$winnerName won the toss and elected to $_electedTo first.',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: () {
              ref.read(matchSetupProvider.notifier).setToss(
                    winnerTeamId: _winnerTeamId,
                    electedTo: _electedTo,
                  );
              context.push('/matches/setup/openers');
            },
            child: const Text('Continue to Openers'),
          ),
        ),
      ),
    );
  }
}

class _SelectButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SelectButton({
    required this.label,
    this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
              : (isDark ? AppColors.darkCard : AppColors.lightCard),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 18,
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : (isDark
                        ? AppColors.darkMutedForeground
                        : AppColors.lightMutedForeground),
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : null,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
