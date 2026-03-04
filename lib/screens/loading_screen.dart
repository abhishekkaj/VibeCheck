import 'dart:async';
import 'package:flutter/material.dart';
import 'package:haptic_feedback/haptic_feedback.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../core/theme.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> with SingleTickerProviderStateMixin {
  Timer? _vibrationTimer;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  
  RewardedAd? _rewardedAd;
  bool _isRewardedAdLoaded = false;

  @override
  void initState() {
    super.initState();
    _startHapticHeartbeat();
    _loadRewardedAd();
    
    _pulseController = AnimationController(
       vsync: this,
       duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: 'ca-app-pub-1852664645579026/3540573845', // Official Digital Eagle Rewarded Ad Unit ID
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          setState(() {
            _rewardedAd = ad;
            _isRewardedAdLoaded = true;
          });
        },
        onAdFailedToLoad: (error) {
          _isRewardedAdLoaded = false;
        },
      ),
    );
  }

  void _showRewardedAd() {
    if (_rewardedAd != null) {
      _rewardedAd!.show(onUserEarnedReward: (AdWithoutView ad, RewardItem rewardItem) {
        // Here we could set a flag in a provider/state to use a more savage prompt in ai_service
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Roast Upgraded: Prepare to be destroyed! 🔥'),
            backgroundColor: Colors.redAccent,
          ),
        );
      });
      // Load the next ad
      _loadRewardedAd();
    }
  }

  void _startHapticHeartbeat() async {
    bool canVibrate = await Haptics.canVibrate();
    if (canVibrate) {
      _vibrationTimer = Timer.periodic(const Duration(milliseconds: 1500), (timer) async {
        await Haptics.vibrate(HapticsType.heavyImpact);
      });
    }
  }

  @override
  void dispose() {
    _vibrationTimer?.cancel();
    _pulseController.dispose();
    _rewardedAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.obsidianDark,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(flex: 3),
            ScaleTransition(
              scale: _pulseAnimation,
              child: const Icon(
                Icons.analytics_outlined,
                color: AppTheme.neonLime,
                size: 80,
              ),
            ),
            const SizedBox(height: 40),
            Text(
              'ANALYZING YOUR FIT...',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppTheme.neonLime,
                letterSpacing: 3,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Consulting the TikTok style gods.',
              style: TextStyle(color: AppTheme.lightGray),
            ),
            const Spacer(flex: 2),
            if (_isRewardedAdLoaded)
              Padding(
                padding: const EdgeInsets.only(bottom: 60.0),
                child: TweenAnimationBuilder(
                  duration: const Duration(seconds: 1),
                  tween: Tween<double>(begin: 0, end: 1),
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value,
                      child: child,
                    );
                  },
                  child: ElevatedButton.icon(
                    onPressed: _showRewardedAd,
                    icon: const Text('🌶️', style: TextStyle(fontSize: 18)),
                    label: const Text(
                      'Want a more Savage Roast?',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent.withOpacity(0.1),
                      foregroundColor: Colors.redAccent,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                      side: const BorderSide(color: Colors.redAccent, width: 1.5),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
