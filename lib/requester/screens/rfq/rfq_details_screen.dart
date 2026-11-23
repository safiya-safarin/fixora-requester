import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/rfq_list_provider.dart';
import '../../providers/profile_provider.dart';
import '../../../shared/models/rfq_details_model.dart';
import '../../../shared/constants/api_list.dart';

class RfqDetailsScreen extends StatefulWidget {
  final String rfqId;

  const RfqDetailsScreen({super.key, required this.rfqId});

  @override
  State<RfqDetailsScreen> createState() => _RfqDetailsScreenState();
}

class _RfqDetailsScreenState extends State<RfqDetailsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<RfqListProvider>().fetchRfqDetails(widget.rfqId);
    });
  }

  String _displayValue(dynamic value) {
    if (value == null) {
      return 'N/A';
    }
    if (value is String && value.trim().isEmpty) {
      return 'N/A';
    }
    return value.toString();
  }

  String _displayAmount(double? amount, String? currency) {
    if (amount == null) return 'N/A';
    final currencyValue = currency == null || currency.trim().isEmpty
        ? ''
        : '$currency ';
    return '$currencyValue${amount.toStringAsFixed(2)}';
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return DateFormat('dd MMM yyyy • hh:mm a').format(date);
  }

  String _formatSubmittedDate(DateTime? date) {
    if (date == null) return 'N/A';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final aDate = DateTime(date.year, date.month, date.day);

    String datePart;
    if (aDate == today) {
      datePart = 'Today';
    } else if (aDate == today.subtract(const Duration(days: 1))) {
      datePart = 'Yesterday';
    } else {
      datePart = DateFormat('dd MMM yyyy').format(date);
    }

    return 'Submitted $datePart • ${DateFormat('HH:mm').format(date)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Request Details',
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),
      body: Consumer<RfqListProvider>(
        builder: (context, provider, child) {
          if (provider.isDetailsLoading) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF0F766E)),
            );
          }

          final details = provider.selectedRfqDetails;

          if (details == null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    provider.errorMessage ?? 'Unable to load request details.',
                    style: GoogleFonts.poppins(
                      color: Colors.grey.shade600,
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => provider.fetchRfqDetails(widget.rfqId),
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

          return SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeaderCard(details),
                const SizedBox(height: 16),
                _buildSummaryCard(details),
                const SizedBox(height: 16),
                _buildDescriptionCard(details),
                const SizedBox(height: 16),
                _buildRequirementsCard(details),
                const SizedBox(height: 16),
                _buildAttachmentsCard(details),
                const SizedBox(height: 16),
                _buildProviderResponsesCard(details),
                const SizedBox(height: 16),
                _buildTimelineCard(details),
                const SizedBox(height: 24),
                _buildActionButtons(context),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBaseCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildHeaderCard(RfqDetailsModel details) {
    final status = _displayValue(details.status).toUpperCase();

    String title = _displayValue(details.projectTitle);
    if (title == 'N/A') {
      title = _displayValue(details.categoryName);
    }

    return _buildBaseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    height: 1.3,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F4EA), // Light green background
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E8E3E), // Dark green text
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Job ID: ${_displayValue(details.rfqNumber)}',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Request ID: ${_displayValue(details.requestNumber)}',
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          Builder(
            builder: (context) {
              final isDomestic =
                  Provider.of<ProfileProvider?>(context)?.isDomestic ?? false;
              if (!isDomestic &&
                  details.companyName != null &&
                  details.companyName!.trim().isNotEmpty) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      'Company: ${details.companyName}',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                );
              }
              return const SizedBox.shrink();
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: Colors.grey.shade600,
              ),
              const SizedBox(width: 4),
              Text(
                _displayValue(details.location),
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text('•', style: TextStyle(color: Colors.grey.shade400)),
              ),
              Icon(Icons.access_time, size: 16, color: Colors.grey.shade600),
              const SizedBox(width: 4),
              Text(
                _formatSubmittedDate(details.createdAt),
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(RfqDetailsModel details) {
    return _buildBaseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SUMMARY',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildSummaryItem(
                  'CATEGORY',
                  _displayValue(details.categoryName),
                ),
              ),
              Expanded(
                child: _buildSummaryItem(
                  'LOCATION',
                  _displayValue(details.location),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildSummaryItem(
                  'DATE & TIME',
                  _formatDate(details.dateAndTime),
                ),
              ),
              Expanded(
                child: _buildSummaryItem(
                  'FREQUENCY',
                  _displayValue(details.frequency),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Divider(color: Colors.grey.shade200, height: 1),
          const SizedBox(height: 20),
          Text(
            'BUDGET RANGE',
            style: GoogleFonts.poppins(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _displayAmount(details.amount, details.currency),
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildDescriptionCard(RfqDetailsModel details) {
    return _buildBaseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Description',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _displayValue(details.description),
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: Colors.grey.shade700,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRequirementsCard(RfqDetailsModel details) {
    List<String> validRequirements = (details.requirements ?? [])
        .map((r) => _displayValue(r))
        .where((r) => r != 'N/A')
        .toList();

    return _buildBaseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Requirements',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: (validRequirements.isEmpty ? ['N/A'] : validRequirements)
                .map((reqText) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      reqText,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.black87,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                })
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentsCard(RfqDetailsModel details) {
    final attachments = details.attachments ?? [];
    return _buildBaseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Attachments',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          if (attachments.isEmpty)
            Text(
              'N/A',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.grey.shade700,
              ),
            )
          else
            ...attachments.map((attachment) {
              final fileNameLower = attachment.fileName?.toLowerCase() ?? '';
              final fileTypeLower = attachment.fileType?.toLowerCase() ?? '';
              final isPdf =
                  fileTypeLower.contains('pdf') ||
                  fileNameLower.endsWith('.pdf');
              final isImage =
                  fileTypeLower.contains('image') ||
                  fileNameLower.endsWith('.jpg') ||
                  fileNameLower.endsWith('.jpeg') ||
                  fileNameLower.endsWith('.png');

              final displayFileName = _displayValue(attachment.fileName);
              final displayFileSize = attachment.fileSize != null
                  ? '${attachment.fileSize} MB'
                  : 'N/A';

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade200),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: isPdf
                            ? const Color(0xFFFFEBEE)
                            : (isImage
                                  ? const Color(0xFFE3F2FD)
                                  : const Color(0xFFF5F5F5)),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        isPdf
                            ? Icons.picture_as_pdf
                            : (isImage ? Icons.image : Icons.insert_drive_file),
                        color: isPdf
                            ? Colors.red.shade400
                            : (isImage
                                  ? Colors.blue.shade400
                                  : Colors.grey.shade600),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayFileName,
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            displayFileSize,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_displayValue(attachment.url) != 'N/A')
                      IconButton(
                        icon: Icon(
                          Icons.file_download_outlined,
                          color: Colors.grey.shade400,
                        ),
                        onPressed: () {
                          String url = attachment.url!;
                          if (!url.startsWith('http')) {
                            url = '${ApiList.baseUrl}$url';
                          }
                          debugPrint('Downloading from: $url');
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Downloading $displayFileName...'),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildProviderResponsesCard(RfqDetailsModel details) {
    final providerResponses = details.providerResponses ?? [];
    final count = providerResponses.length;
    return _buildBaseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PROVIDER RESPONSES',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            count > 0 ? '$count providers are preparing quotations' : 'N/A',
            style: GoogleFonts.poppins(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 16),
          if (providerResponses.isEmpty)
            Text(
              'N/A',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.grey.shade700,
              ),
            )
          else
            ...providerResponses.map((provider) {
              final String statusText = _displayValue(provider.status);
              final String statusLower = statusText.toLowerCase();

              Color statusColor = Colors.grey.shade600;
              if (statusLower.contains('preparing')) {
                statusColor = Colors.orange;
              } else if (statusLower.contains('received')) {
                statusColor = const Color(0xFF1E8E3E);
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF3F4F6),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: const Icon(
                        Icons.business,
                        color: Colors.blueAccent,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _displayValue(provider.providerName),
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            statusText,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: statusColor,
                              fontWeight: statusLower.contains('received')
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildTimelineCard(RfqDetailsModel details) {
    final String rfqStatus = _displayValue(details.status).toUpperCase();

    bool isSent = rfqStatus != 'OPEN';
    bool isPreparingActive = rfqStatus == 'SENT';
    bool isPreparingCompleted =
        rfqStatus == 'RECEIVED' ||
        rfqStatus == 'ACCEPTED' ||
        rfqStatus == 'COMPLETED';
    bool isReceivedActive = rfqStatus == 'RECEIVED';
    bool isReceivedCompleted =
        rfqStatus == 'ACCEPTED' || rfqStatus == 'COMPLETED';

    return _buildBaseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Request Timeline',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 20),
          _buildTimelineItem(
            title: 'Request Created',
            subtitle: _formatDate(details.createdAt),
            isCompleted: true,
            isLast: false,
          ),
          _buildTimelineItem(
            title: 'Request Sent to Providers',
            subtitle: isSent ? _formatDate(details.sentAt) : 'Pending',
            isCompleted: isSent,
            isCurrent: !isSent,
            isLast: false,
          ),
          _buildTimelineItem(
            title: 'Updated',
            subtitle: _formatDate(details.updatedAt),
            isCompleted: isPreparingCompleted,
            isCurrent: isPreparingActive,
            isPending: !isPreparingActive && !isPreparingCompleted,
            isLast: false,
          ),
          _buildTimelineItem(
            title: 'Quotations Received',
            subtitle: isReceivedCompleted
                ? 'Completed'
                : (isReceivedActive ? 'Active now' : 'Pending'),
            isCompleted: isReceivedCompleted,
            isCurrent: isReceivedActive,
            isPending: !isReceivedActive && !isReceivedCompleted,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem({
    required String title,
    required String subtitle,
    bool isCompleted = false,
    bool isCurrent = false,
    bool isPending = false,
    bool isLast = false,
  }) {
    Color dotColor = Colors.grey.shade300;
    if (isCompleted) dotColor = const Color(0xFF1E8E3E);
    if (isCurrent) dotColor = Colors.orange;

    Color textColor = isPending ? Colors.grey.shade400 : Colors.black87;
    Color subtitleColor = isPending
        ? Colors.grey.shade300
        : Colors.grey.shade600;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 12,
              height: 12,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor,
                border: isCurrent
                    ? Border.all(
                        color: Colors.orange.withValues(alpha: 0.3),
                        width: 4,
                      )
                    : null,
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 40,
                color: isCompleted
                    ? const Color(0xFF1E8E3E)
                    : Colors.grey.shade200,
              ),
          ],
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: GoogleFonts.poppins(fontSize: 11, color: subtitleColor),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: () {
              // TODO: Navigate to Provider Responses Screen
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1A1A1A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: Text(
              'View Provider Responses',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 54,
          child: OutlinedButton(
            onPressed: () {
              // TODO: Navigate to Edit Request Screen
            },
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.white,
              side: BorderSide(color: Colors.grey.shade300),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 0,
            ),
            child: Text(
              'Edit Request',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
