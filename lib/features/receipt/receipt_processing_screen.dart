import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../providers.dart';
import 'receipt_confirm_screen.dart';

class ReceiptProcessingScreen extends ConsumerStatefulWidget {
  final String imagePath;

  const ReceiptProcessingScreen({super.key, required this.imagePath});

  @override
  ConsumerState<ReceiptProcessingScreen> createState() =>
      _ReceiptProcessingScreenState();
}

class _ReceiptProcessingScreenState
    extends ConsumerState<ReceiptProcessingScreen> {
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _process();
  }

  Future<void> _process() async {
    try {
      final ocr = await ref
          .read(receiptOcrServiceProvider)
          .processReceipt(widget.imagePath);
      final categoryId = await ref
          .read(categoryRuleServiceProvider)
          .matchCategoryId(
            merchant: ocr.parsed.merchant,
            sourceText: ocr.parsed.rawText,
          );
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => ReceiptConfirmScreen(
            attachmentPath: ocr.savedAttachmentPath,
            initialAmount: ocr.parsed.amount,
            initialMerchant: ocr.parsed.merchant,
            initialDate: ocr.parsed.occurredAt,
            initialCategoryId: categoryId,
            confidence: ocr.parsed.confidence,
            rawText: ocr.parsed.rawText,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Gagal membaca teks struk otomatis. Coba ulangi foto atau isi nominal manual.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.charcoal,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.paper,
                      minimumSize: const Size(64, 44),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(AppIcons.chevronLeft, size: 16),
                        SizedBox(width: 4),
                        Text('Batal'),
                      ],
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Memproses Struk',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'PlusJakartaSans',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.paper,
                      ),
                    ),
                  ),
                  const SizedBox(width: 68),
                ],
              ),
              Expanded(
                child: Center(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.xxl),
                    decoration: BoxDecoration(
                      color: AppColors.cameraFrame,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.paper.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.cameraStroke,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            AppIcons.scanLine,
                            color: AppColors.paper,
                            size: 24,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          _errorMessage ?? 'Membaca teks struk...',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'PlusJakartaSans',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.paper,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          'Mengekstrak nama toko, tanggal, dan total belanja di perangkat ini.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.paper.withValues(alpha: 0.72),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        if (_errorMessage == null)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                            child: LinearProgressIndicator(
                              minHeight: 5,
                              backgroundColor: AppColors.paper.withValues(
                                alpha: 0.12,
                              ),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.sage,
                              ),
                            ),
                          )
                        else ...[
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.paper,
                              foregroundColor: AppColors.charcoal,
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                            child: const Text('Ulangi foto'),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.paper,
                            ),
                            onPressed: () {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute<void>(
                                  builder: (_) => ReceiptConfirmScreen(
                                    attachmentPath: widget.imagePath,
                                    confidence: 0.25,
                                    rawText: '',
                                  ),
                                ),
                              );
                            },
                            child: const Text('Lanjut isi manual'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
