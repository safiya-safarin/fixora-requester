import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../providers/rfq_list_provider.dart';
import '../../widgets/rfq/rfq_list_card.dart';
import '../quotations/double_payment_proposal_detail_screen.dart';
import '../../models/mock_requester_models.dart';
import '../project_completion/single_payment_completion/project_completed_screen.dart';
import '../project_completion/double_payment_completion/completed_work_details_screen.dart';

class RFQListScreen extends StatefulWidget {
  final String? initialFilter;

  const RFQListScreen({super.key, this.initialFilter});

  @override
  State<RFQListScreen> createState() => _RFQListScreenState();
}

class _RFQListScreenState extends State<RFQListScreen> {
  static const List<String> _filterLabels = RfqListProvider.filterLabels;

  // One persistent controller — must NOT be created inside build()
  final ScrollController _filterScrollController = ScrollController();

  // One GlobalKey per filter pill, placed on the SIZED AnimatedContainer
  final Map<String, GlobalKey> _filterKeys = {
    for (final f in _filterLabels) f: GlobalKey(),
  };

  // Key placed on the SizedBox that wraps the SingleChildScrollView,
  // so we can measure the visible viewport width.
  final GlobalKey _filterViewportKey = GlobalKey();

  late final RfqListProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = context.read<RfqListProvider>();
    _provider.addListener(_handleProviderFilterChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _provider.fetchRfqs(force: true);

      final initial = _provider.normalizeFilter(widget.initialFilter);
      debugPrint('RFQ filter initial: $initial');
      _provider.setFilter(initial);

      _scheduleScrollTo(initial);
    });
  }

  void _handleProviderFilterChanged() {
    if (!mounted) return;

    final selected = _provider.selectedFilter;
    if (_filterLabels.contains(selected)) {
      _scheduleScrollTo(selected);
    }
  }

  @override
  void dispose() {
    _provider.removeListener(_handleProviderFilterChanged);
    _filterScrollController.dispose();
    super.dispose();
  }

  /// Enqueues a post-frame callback so the target pill is definitely rendered.
  void _scheduleScrollTo(String filter) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _scrollToFilter(filter);
      }
    });
  }

  /// Scrolls the filter row so the pill for [filter] is fully visible.
  /// Uses the selected filter's actual RenderBox and the viewport box
  /// to calculate the minimum adjustment instead of hard-coded offsets.
  void _scrollToFilter(String filter) {
    if (!mounted) return;
    debugPrint('Scrolling to filter: $filter');

    final pillKey = _filterKeys[filter];
    if (pillKey == null || pillKey.currentContext == null) {
      debugPrint('Filter context not available for: $filter');
      return;
    }

    if (!_filterScrollController.hasClients) {
      debugPrint('ScrollController has no clients yet for $filter');
      return;
    }

    final pillContext = pillKey.currentContext!;
    final pillBox = pillContext.findRenderObject() as RenderBox?;
    if (pillBox == null || !pillBox.hasSize) {
      debugPrint('RenderBox not ready for $filter');
      return;
    }

    final viewportContext = _filterViewportKey.currentContext;
    if (viewportContext == null) {
      debugPrint('Viewport context not available');
      return;
    }

    final viewportBox = viewportContext.findRenderObject() as RenderBox?;
    if (viewportBox == null || !viewportBox.hasSize) {
      debugPrint('Viewport RenderBox not ready');
      return;
    }

    final pillGlobal = pillBox.localToGlobal(Offset.zero);
    final pillLeft = pillGlobal.dx;
    final pillRight = pillLeft + pillBox.size.width;

    final viewportGlobal = viewportBox.localToGlobal(Offset.zero);
    final viewportLeft = viewportGlobal.dx;
    final viewportRight = viewportLeft + viewportBox.size.width;

    final currentOffset = _filterScrollController.offset;
    final maxOffset = _filterScrollController.position.maxScrollExtent;

    // Keep the selected pill fully inside the visible row with a safe edge margin.
    const edgePadding = 4.0;
    double desiredOffset = currentOffset;

    if (pillLeft < viewportLeft + edgePadding) {
      // Filter is partially clipped on the left: move the scrollLeft until the
      // left edge of the selected pill is inside the viewport.
      desiredOffset = currentOffset - (viewportLeft + edgePadding - pillLeft);
    } else if (pillRight > viewportRight - edgePadding) {
      // Filter is partially clipped on the right: move the scrollRight until the
      // right edge of the selected pill is inside the viewport.
      desiredOffset = currentOffset + (pillRight - viewportRight + edgePadding);
    }

    desiredOffset = desiredOffset.clamp(0.0, maxOffset);

    if ((desiredOffset - currentOffset).abs() > 1.0) {
      debugPrint(
        'Animating scroll $currentOffset → $desiredOffset for "$filter"',
      );
      _filterScrollController.animateTo(
        desiredOffset,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              // ── Horizontal filter row ─────────────────────────────────────
              LayoutBuilder(
                builder: (context, constraints) {
                  return ConstrainedBox(
                    key: _filterViewportKey,
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth,
                      minWidth: constraints.maxWidth,
                    ),
                    child: SingleChildScrollView(
                      controller: _filterScrollController,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      clipBehavior: Clip.hardEdge,
                      physics: const ClampingScrollPhysics(),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ..._filterLabels.map((filter) {
                            return Padding(
                              padding: const EdgeInsets.only(right: 12),
                              child: _buildFilterTab(filter),
                            );
                          }),
                          const SizedBox(width: 20),
                        ],
                      ),
                    ),
                  );
                },
              ),

              // ── Search bar ────────────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: TextField(
                            onChanged: (value) {
                              context.read<RfqListProvider>().setSearchQuery(
                                value,
                              );
                            },
                            decoration: InputDecoration(
                              hintText: 'Search requests or location',
                              hintStyle: GoogleFonts.poppins(
                                color: Colors.grey.shade400,
                                fontSize: 14,
                              ),
                              prefixIcon: Icon(
                                Icons.search,
                                color: Colors.grey.shade400,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SizedBox(
                        width: 52,
                        height: 52,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.tune, color: Colors.black54),
                            onPressed: () {
                              // TODO: Implement advanced filters if needed
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // ── RFQ list ──────────────────────────────────────────────────
              Expanded(
                child: Consumer<RfqListProvider>(
                  builder: (context, provider, child) {
                    if (provider.isLoading) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF0F766E),
                        ),
                      );
                    }
                    if (provider.errorMessage != null) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 64,
                              color: Colors.red.shade300,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              provider.errorMessage!,
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () => provider.fetchRfqs(force: true),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0F766E),
                              ),
                              child: Text(
                                'Retry',
                                style: GoogleFonts.poppins(color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    final rfqs = provider.filteredRfqs;

                    if (rfqs.isEmpty) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.assignment_outlined,
                              size: 64,
                              color: Colors.grey.shade300,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No Jobs found',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                color: Colors.grey.shade500,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    return RefreshIndicator(
                      onRefresh: () => provider.fetchRfqs(force: true),
                      color: const Color(0xFF0F766E),
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(
                          left: 20,
                          right: 20,
                          top: 8,
                          bottom: 120,
                        ),
                        itemCount: rfqs.length,
                        itemBuilder: (context, index) {
                          return RfqListCard(
                            rfq: rfqs[index],
                            onTap: () {
                              final rfqProvider = context
                                  .read<RfqListProvider>();
                              final isCompleted =
                                  rfqs[index].status?.toLowerCase() ==
                                      'completed' ||
                                  rfqProvider.selectedFilter == 'Completed';

                              if (isCompleted) {
                                if (requiresAdvancePayment) {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          CompletedWorkDetailsScreen(
                                            requiresAdvancePayment:
                                                requiresAdvancePayment,
                                          ),
                                    ),
                                  );
                                } else {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ProjectCompletedScreen(
                                        requiresAdvancePayment:
                                            requiresAdvancePayment,
                                      ),
                                    ),
                                  );
                                }
                              } else {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                        ChangeNotifierProvider.value(
                                          value: rfqProvider,
                                          child:
                                              DoublePaymentProposalDetailScreen(
                                                rfqId: rfqs[index].rfqId,
                                                requiresAdvancePayment:
                                                    requiresAdvancePayment,
                                              ),
                                        ),
                                  ),
                                );
                              }
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterTab(String label) {
    return Consumer<RfqListProvider>(
      builder: (context, provider, child) {
        final isSelected = provider.selectedFilter == label;

        return GestureDetector(
          onTap: () {
            debugPrint('RFQ filter selected: $label');
            provider.setFilter(label);
            // Schedule scroll AFTER the provider notifies + widgets rebuild
            _scheduleScrollTo(label);
          },
          child: AnimatedContainer(
            // Key is on the SIZED widget so findRenderObject() returns
            // the correct sized RenderBox for position calculation.
            key: _filterKeys[label],
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF1E1E1E) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: isSelected
                  ? null
                  : Border.all(color: Colors.grey.shade200),
            ),
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : Colors.grey.shade600,
              ),
            ),
          ),
        );
      },
    );
  }
}
