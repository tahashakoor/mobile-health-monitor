import 'package:flutter/material.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:device_info_plus/device_info_plus.dart';

void main() {
  runApp(const MobileHealthMonitor());
}

class MobileHealthMonitor extends StatelessWidget {
  const MobileHealthMonitor({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Mobile Health Monitor',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B0F0D),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8BE28B),
          brightness: Brightness.dark,
        ),
      ),
      home: const Dashboard(),
    );
  }
}

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final Battery battery = Battery();
  final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();

  int batteryLevel = 0;
  String batteryState = 'Checking...';

  double storageUsed = 0;
  double memoryUsed = 0;

  String deviceName = 'Android Device';
  String androidVersion = 'Android';

  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadDeviceData();

    battery.onBatteryStateChanged.listen((state) {
      if (!mounted) return;

      setState(() {
        batteryState = getBatteryStateText(state);
      });
    });
  }

  Future<void> loadDeviceData() async {
    try {
      final level = await battery.batteryLevel;
      final state = await battery.batteryState;

      final info = await deviceInfo.androidInfo;

      final totalStorage = info.totalDiskSize.toDouble();
      final freeStorage = info.freeDiskSize.toDouble();

      double storage = 0;

      if (totalStorage > 0) {
        storage = ((totalStorage - freeStorage) / totalStorage) * 100;
      }

      final totalRam = info.physicalRamSize.toDouble();
      final availableRam = info.availableRamSize.toDouble();

      double memory = 0;

      if (totalRam > 0) {
        memory = ((totalRam - availableRam) / totalRam) * 100;
      }

      if (!mounted) return;

      setState(() {
        batteryLevel = level;
        batteryState = getBatteryStateText(state);

        storageUsed = storage.clamp(0, 100);
        memoryUsed = memory.clamp(0, 100);

        deviceName = '${info.manufacturer} ${info.model}';
        androidVersion = 'Android ${info.version.release}';

        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
      });
    }
  }

  String getBatteryStateText(BatteryState state) {
    switch (state) {
      case BatteryState.charging:
        return 'Charging';

      case BatteryState.full:
        return 'Fully Charged';

      case BatteryState.discharging:
        return 'Discharging';

      case BatteryState.connectedNotCharging:
        return 'Connected';

      default:
        return 'Unknown';
    }
  }

  int get healthScore {
    int score = 100;

    if (batteryLevel < 20) {
      score -= 20;
    } else if (batteryLevel < 40) {
      score -= 10;
    }

    if (storageUsed > 90) {
      score -= 20;
    } else if (storageUsed > 80) {
      score -= 10;
    }

    if (memoryUsed > 90) {
      score -= 20;
    } else if (memoryUsed > 80) {
      score -= 10;
    }

    return score.clamp(0, 100);
  }

  String get healthText {
    if (healthScore >= 80) {
      return 'Excellent';
    } else if (healthScore >= 60) {
      return 'Good';
    } else if (healthScore >= 40) {
      return 'Needs Attention';
    } else {
      return 'Critical';
    }
  }

  Color get healthColor {
    if (healthScore >= 80) {
      return const Color(0xFF8BE28B);
    } else if (healthScore >= 60) {
      return Colors.orange;
    } else {
      return Colors.redAccent;
    }
  }

  String formatStorage(double percentage) {
    return '${percentage.toStringAsFixed(0)}%';
  }

  String formatMemory(double percentage) {
    return '${percentage.toStringAsFixed(0)}%';
  }

  Future<void> runHealthCheck() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return const Center(
          child: CircularProgressIndicator(),
        );
      },
    );

    await Future.delayed(const Duration(milliseconds: 900));

    await loadDeviceData();

    if (!mounted) return;

    Navigator.pop(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151A17),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.verified_rounded,
                    color: healthColor,
                    size: 30,
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Health Check Complete',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              ResultRow(
                title: 'Battery',
                value: '$batteryLevel%',
                good: batteryLevel >= 20,
              ),

              ResultRow(
                title: 'Storage',
                value: formatStorage(storageUsed),
                good: storageUsed < 85,
              ),

              ResultRow(
                title: 'Memory',
                value: formatMemory(memoryUsed),
                good: memoryUsed < 85,
              ),

              ResultRow(
                title: 'Power',
                value: batteryState,
                good: true,
              ),

              const SizedBox(height: 20),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: healthColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Text(
                      '$healthScore',
                      style: TextStyle(
                        color: healthColor,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Device Health Score\n$healthText',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: loadDeviceData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // HEADER
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mobile Health',
                          style: TextStyle(
                            fontSize: 27,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Device monitoring',
                          style: TextStyle(
                            color: Colors.white54,
                          ),
                        ),
                      ],
                    ),

                    Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: const Color(0xFF18201A),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.settings_outlined,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 28),

                // HEALTH CIRCLE
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 28,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF121713),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: const Color(0xFF263229),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'DEVICE HEALTH',
                        style: TextStyle(
                          color: Colors.white54,
                          letterSpacing: 2,
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(height: 18),

                      SizedBox(
                        width: 170,
                        height: 170,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 170,
                              height: 170,
                              child: CircularProgressIndicator(
                                value: healthScore / 100,
                                strokeWidth: 13,
                                backgroundColor:
                                const Color(0xFF29332B),
                                valueColor:
                                AlwaysStoppedAnimation<Color>(
                                  healthColor,
                                ),
                              ),
                            ),

                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$healthScore',
                                  style: TextStyle(
                                    fontSize: 47,
                                    fontWeight: FontWeight.bold,
                                    color: healthColor,
                                  ),
                                ),
                                const Text(
                                  'SCORE',
                                  style: TextStyle(
                                    color: Colors.white54,
                                    fontSize: 11,
                                    letterSpacing: 2,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 15),

                      Text(
                        healthText,
                        style: TextStyle(
                          color: healthColor,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        deviceName,
                        style: const TextStyle(
                          color: Colors.white54,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                const Text(
                  'Live Status',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: StatusCard(
                        icon: Icons.battery_5_bar_rounded,
                        title: 'Battery',
                        value: '$batteryLevel%',
                        subtitle: batteryState,
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: StatusCard(
                        icon: Icons.storage_rounded,
                        title: 'Storage',
                        value: formatStorage(storageUsed),
                        subtitle: 'Used',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: StatusCard(
                        icon: Icons.memory_rounded,
                        title: 'Memory',
                        value: formatMemory(memoryUsed),
                        subtitle: 'Used',
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: StatusCard(
                        icon: Icons.power_rounded,
                        title: 'Power',
                        value: batteryState,
                        subtitle: 'Status',
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 26),

                // DEVICE INFO
                const Text(
                  'Device',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 12),

                InfoTile(
                  icon: Icons.phone_android_rounded,
                  title: 'Model',
                  value: deviceName,
                ),

                InfoTile(
                  icon: Icons.android_rounded,
                  title: 'Operating System',
                  value: androidVersion,
                ),

                const SizedBox(height: 18),

                // RUN CHECK
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: FilledButton.icon(
                    onPressed: loading ? null : runHealthCheck,
                    icon: const Icon(
                      Icons.health_and_safety_rounded,
                    ),
                    label: const Text(
                      'RUN FULL DEVICE CHECK',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                const Center(
                  child: Text(
                    'All checks run locally on your device',
                    style: TextStyle(
                      color: Colors.white38,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// STATUS CARD
// ============================================================

class StatusCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final String subtitle;

  const StatusCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFF151A17),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF263229),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: const Color(0xFF8BE28B),
            size: 29,
          ),

          const SizedBox(height: 14),

          Text(
            title,
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            subtitle,
            style: const TextStyle(
              color: Color(0xFF8BE28B),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// INFO TILE
// ============================================================

class InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const InfoTile({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF151A17),
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: const Color(0xFF8BE28B),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white60,
              ),
            ),
          ),

          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// SCAN RESULT ROW
// ============================================================

class ResultRow extends StatelessWidget {
  final String title;
  final String value;
  final bool good;

  const ResultRow({
    super.key,
    required this.title,
    required this.value,
    required this.good,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Icon(
            good
                ? Icons.check_circle_rounded
                : Icons.warning_rounded,
            color: good
                ? const Color(0xFF8BE28B)
                : Colors.orange,
            size: 22,
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white70,
              ),
            ),
          ),

          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}