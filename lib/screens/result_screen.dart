import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:confetti/confetti.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../core/theme.dart';
import '../services/streak_service.dart';

class ResultScreen extends StatefulWidget {
  final String imagePath;
  
  const ResultScreen({super.key, required this.imagePath});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  final ScreenshotController _screenshotController = ScreenshotController();
  final ConfettiController _confettiController = ConfettiController(duration: const Duration(seconds: 3));
  final StreakService _streakService = StreakService();
  
  BannerAd? _bannerAd;
  RewardedAd? _rewardedAd;
  bool _isBannerAdLoaded = false;
  bool _isRewardedAdLoaded = false;
  bool _hasSurvivorBadge = false;
  
  // Hardcoded for now
  final double score = 8.5; 
  String roastText = '"Okay bestie, giving very much main character energy today. This fit is absolutely fire. Slay!"';

  @override
  void initState() {
    super.initState();
    _initData();
    _loadBannerAd();
    _loadRewardedAd();
  }

  void _loadRewardedAd() {
    // Official Digital Eagle Rewarded Ad Unit ID
    RewardedAd.load(
      adUnitId: 'ca-app-pub-1852664645579026/3540573845', // Rewarded Ad Unit ID from AdMob console
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          setState(() {
            _rewardedAd = ad;
            _isRewardedAdLoaded = true;
          });
        },
        onAdFailedToLoad: (LoadAdError error) {
          setState(() {
            _isRewardedAdLoaded = false;
          });
        },
      ),
    );
  }

  Future<void> _initData() async {
    await _streakService.recordRoast();
    bool badge = await _streakService.hasSurvivorBadge();
    setState(() {
      _hasSurvivorBadge = badge;
    });

    if (score >= 7.0) {
      _confettiController.play();
    }
  }

  void _loadBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: 'ca-app-pub-1852664645579026/8723929407', // Official Digital Eagle Banner Ad Unit ID
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          setState(() {
            _isBannerAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _bannerAd?.dispose();
    _rewardedAd?.dispose();
    super.dispose();
  }

  Future<void> _shareReceipt() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Generating Slay Receipt...'), duration: Duration(seconds: 1)),
    );

    // Give UI a moment to fully lay out before screenshot
    await Future.delayed(const Duration(milliseconds: 500));

    final imageBytes = await _screenshotController.captureFromWidget(
      VibeIDCard(
        imagePath: widget.imagePath,
        score: score,
        roastText: roastText,
        hasSurvivorBadge: _hasSurvivorBadge,
      ),
      context: context,
    );
    
    final directory = await getTemporaryDirectory();
    final imageFile = await File('${directory.path}/slay_card.png').create();
    await imageFile.writeAsBytes(imageBytes);
    
    String shareText = 'Just got Vibe Checked! AI says I\'m $score/10. Do you dare? 💀 #VibeCheckApp';
    await Share.shareXFiles([XFile(imageFile.path)], text: shareText);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.obsidianDark,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background Image
          Container(
            color: AppTheme.obsidianDark,
            child: Opacity(
              opacity: 0.1,
              child: Image.network(
                'https://picsum.photos/seed/fashion/800/1200',
                fit: BoxFit.cover,
              ),
            ),
          ),
          
          SafeArea(
            child: Column(
              children: [
                // Top Bar
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white, size: 32),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                
                // Content
                Expanded(
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Render Slay Card for UI
                          Stack(
                            alignment: Alignment.topCenter,
                            children: [
                              VibeIDCard(
                                imagePath: widget.imagePath,
                                score: score,
                                roastText: roastText,
                                hasSurvivorBadge: _hasSurvivorBadge,
                              ),
                              ConfettiWidget(
                                confettiController: _confettiController,
                                blastDirectionality: BlastDirectionality.explosive, // Omni-directional
                                maxBlastForce: 5,
                                minBlastForce: 2,
                                emissionFrequency: 0.05,
                                numberOfParticles: 50,
                                gravity: 0.1,
                                colors: const [AppTheme.neonLime, Colors.greenAccent],
                              ),
                            ],
                          ),
                          
                          const SizedBox(height: 32),
                          
                          Hero(
                            tag: 'shutter_button',
                            child: ElevatedButton.icon(
                              onPressed: _shareReceipt,
                              icon: const Icon(Icons.share, size: 24),
                              label: const Text('Share to Story'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.neonLime,
                                foregroundColor: AppTheme.obsidianDark,
                                padding: const EdgeInsets.symmetric(vertical: 20),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () {
                              if (_isRewardedAdLoaded && _rewardedAd != null) {
                                _rewardedAd!.show(onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
                                  setState(() {
                                    roastText = '🔥 SAVAGE ROAST 🔥\nYou look like you hit "randomize" on the character creation screen in real life.';
                                  });
                                });
                                // Setup for next click
                                _loadRewardedAd();
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Savage roast is still loading... wait a sec!')),
                                );
                              }
                            },
                            icon: const Text('🌶️', style: TextStyle(fontSize: 24)),
                            label: const Text('Get Savage Roast'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              foregroundColor: Colors.redAccent,
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              side: const BorderSide(color: Colors.redAccent, width: 2),
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ),
                
                // Banner Ad Anchored to Bottom
                if (_isBannerAdLoaded && _bannerAd != null)
                  Container(
                    color: Colors.black,
                    width: _bannerAd!.size.width.toDouble(),
                    height: _bannerAd!.size.height.toDouble(),
                    child: AdWidget(ad: _bannerAd!),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Separate Widget for the Shareable Card
class VibeIDCard extends StatelessWidget {
  final String imagePath;
  final double score;
  final String roastText;
  final bool hasSurvivorBadge;

  const VibeIDCard({
    super.key,
    required this.imagePath,
    required this.score,
    required this.roastText,
    required this.hasSurvivorBadge,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 340,
      padding: const EdgeInsets.all(4), // For the neon border effect
      decoration: BoxDecoration(
        color: AppTheme.neonLime,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.neonLime.withOpacity(0.5),
            blurRadius: 15,
            spreadRadius: 2,
          )
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.obsidianDark,
          borderRadius: BorderRadius.circular(20),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'OFFICIAL VIBE ID',
              style: TextStyle(fontFamily: 'monospace', fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 2),
            ),
            const Divider(color: AppTheme.neonLime, thickness: 1, height: 20),
            
            // Photo Area
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Colors.grey[900],
                image: DecorationImage(
                  image: FileImage(File(imagePath)),
                  fit: BoxFit.cover,
                ),
              ),
              child: Stack(
                children: [
                  // Slay Watermark
                  if (score > 8.0)
                    Positioned(
                      bottom: 10,
                      right: 10,
                      child: Transform.rotate(
                        angle: -0.2,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.redAccent, width: 3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text('CERTIFIED SLAY', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1)),
                        ),
                      ),
                    ),
                    
                  // Survivor Badge
                  if (hasSurvivorBadge)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: AppTheme.neonLime,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.local_fire_department, color: AppTheme.obsidianDark, size: 24),
                      ),
                    ),
                ],
              ),
            ),
            
            const SizedBox(height: 20),
            Text('$score/10', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: AppTheme.neonLime)),
            const SizedBox(height: 10),
            Text(
              roastText,
              textAlign: TextAlign.center,
              style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(20, (index) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                width: (index % 4 == 0) ? 4 : ((index % 3 == 0) ? 3 : 1.5),
                height: 30,
                color: AppTheme.lightGray,
              )),
            ),
          ],
        ),
      ),
    );
  }
}
