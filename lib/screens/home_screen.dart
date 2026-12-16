import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:datamagic_lite/data/api_service.dart';
import 'package:datamagic_lite/data/app_state.dart';
import 'package:datamagic_lite/data/dataset_repository.dart';
import 'package:datamagic_lite/screens/dashboard_screen.dart';
import 'package:datamagic_lite/screens/settings_screen.dart';
import 'package:datamagic_lite/screens/upload_screen.dart';
import 'package:datamagic_lite/theme/app_style.dart';
import 'package:datamagic_lite/widgets/custom_app_bar.dart';
import 'package:datamagic_lite/widgets/dataset_card.dart';
import 'package:datamagic_lite/widgets/empty_state.dart';
import 'package:datamagic_lite/widgets/primary_button.dart';

class Dataset {
  final String id;
  final String name;
  final String type;
  final int rowCount;
  final String uploadDate;

  const Dataset({
    required this.id,
    required this.name,
    required this.type,
    required this.rowCount,
    required this.uploadDate,
  });
}

/// Home screen showing the current user's uploaded datasets.
///
/// Datasets are scoped to the signed-in user (ownerId) so users only see
/// their own data. Includes a search box to filter datasets by name.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatasetRepository _repository = DatasetRepository();
  final ApiService _apiService = ApiService();

  String _query = '';
  final TextEditingController _searchController = TextEditingController();

  String get _uid {
    final user = AppProvider.of(context).auth.currentUser;
    return user?.uid ?? '';
  }

  void _openDashboard(Dataset dataset) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DashboardScreen(
          datasetName: dataset.name,
          datasetId: dataset.id,
        ),
      ),
    );
  }

  void _openUpload() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => const UploadScreen()));
  }

  Future<void> _deleteDataset(Dataset dataset) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete dataset?'),
        content: Text('Delete ${dataset.name} and all its rows?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await _repository.deleteDataset(dataset.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${dataset.name} deleted')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Delete failed: $e')),
        );
      }
    }
  }

  String _date(DateTime value) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }

  /// Supplementary reference-rate card fetched from a public REST API.
  ///
  /// Demonstrates the Assignment 4 API feature with loading and error states.
  Widget _buildRateCard() {
    return FutureBuilder<Map<String, double>>(
      future: _apiService.latestRates(base: 'USD'),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            decoration: kPanelDecoration,
            padding: const EdgeInsets.all(16),
            child: const Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Loading reference rates...',
                    style: kCaptionStyle,
                  ),
                ),
              ],
            ),
          );
        }
        if (snapshot.hasError) {
          return Container(
            decoration: kPanelDecoration,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 20, color: kErrorColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Reference rates unavailable',
                        style: kCaptionStyle,
                      ),
                      Text(
                        'Live exchange rates require an internet connection.',
                        style: kLabelStyle.copyWith(
                          fontSize: 11,
                          color: kTextSecondaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }
        final rates = snapshot.data ?? <String, double>{};
        final eur = rates['EUR'];
        return Container(
          decoration: kPanelDecoration,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(
                Icons.attach_money_rounded,
                size: 20,
                color: kPrimaryColor,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Reference rate (USD → EUR)',
                      style: kCaptionStyle,
                    ),
                    Text(
                      eur != null
                          ? '1 USD = ${eur.toStringAsFixed(4)} EUR'
                          : 'EUR rate not available',
                      style: kBodyStyle.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<DatasetRecord>>(
      stream: _repository.watchDatasetsSearch(uid: _uid, query: _query),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: kErrorColor, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      'Could not load datasets.',
                      style: kTitleStyle.copyWith(color: kTextPrimaryColor),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Check Firestore rules and connection.\n${snapshot.error}',
                      style: kCaptionStyle,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    PrimaryButton(
                      text: 'Try again',
                      onPressed: () => setState(() {}),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        final records = snapshot.data!;
        final datasets = records.map((r) => Dataset(
          id: r.id,
          name: r.name,
          type: r.type,
          rowCount: r.rowCount,
          uploadDate: _date(r.uploadedAt),
        )).toList();
        final totalRows = datasets.fold<int>(0, (sum, d) => sum + d.rowCount);

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('My datasets', style: kHeadingStyle),
                                const SizedBox(height: 4),
                                Text(
                                  datasets.isEmpty
                                      ? 'Nothing uploaded yet'
                                      : '${datasets.length} ${datasets.length == 1 ? 'dataset' : 'datasets'} with ${formatInt(totalRows)} rows in total',
                                  style: kCaptionStyle,
                                ),
                              ],
                            )),
                            AppIconButton(
                              icon: Icons.settings_outlined,
                              tooltip: 'Settings',
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const SettingsScreen(),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        // Search box
                        Container(
                          decoration: kPanelDecoration,
                          child: TextField(
                            controller: _searchController,
                            onChanged: (value) => setState(() => _query = value),
                            style: kBodyStyle,
                            decoration: InputDecoration(
                              hintText: 'Search datasets by name...',
                              hintStyle: kCaptionStyle.copyWith(
                                color: kTextSecondaryColor.withValues(alpha: 0.6),
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: kTextSecondaryColor,
                                size: 20,
                              ),
                              suffixIcon: _query.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.clear_rounded,
                                        color: kTextSecondaryColor,
                                        size: 20,
                                      ),
                                      onPressed: _clearSearch,
                                    )
                                  : null,
                              filled: true,
                              fillColor: kSurfaceColor,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(kRadiusControl),
                                borderSide: const BorderSide(color: kBorderColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(kRadiusControl),
                                borderSide: const BorderSide(color: kBorderColor),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(kRadiusControl),
                                borderSide: const BorderSide(color: kPrimaryColor, width: 1.6),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildRateCard(),
                      ],
                    ),
                  ),
                ),
                if (datasets.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: EmptyState(
                      icon: Icons.upload_file_rounded,
                      title: 'No datasets yet',
                      subtitle: _query.isNotEmpty
                          ? 'No datasets match "$_query".'
                          : 'Upload a CSV or Excel file and your dashboard is built automatically.',
                      button: PrimaryButton(
                        text: 'Upload file',
                        onPressed: _openUpload,
                        icon: Icons.add_rounded,
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 110),
                    sliver: SliverList.separated(
                      itemCount: datasets.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final d = datasets[index];
                        return DatasetCard(
                          name: d.name,
                          type: d.type,
                          rowCount: d.rowCount,
                          uploadDate: d.uploadDate,
                          onTap: () => _openDashboard(d),
                          onDelete: () => _deleteDataset(d),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _openUpload,
            backgroundColor: kPrimaryColor,
            foregroundColor: Colors.white,
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Upload file', style: TextStyle(
              fontFamily: kFontFamily, fontWeight: FontWeight.w600, fontSize: 15,
            )),
          ),
        );
      },
    );
  }
}
