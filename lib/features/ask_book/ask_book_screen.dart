import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_tokens.dart';
import '../../providers.dart';
import '../../services/book_query_service.dart';
import '../../shared/app_routes.dart';
import '../../shared/sage_hero_scaffold.dart';
import '../transaction_detail/detail_screen.dart';

class AskBookScreen extends ConsumerStatefulWidget {
  const AskBookScreen({super.key});

  @override
  ConsumerState<AskBookScreen> createState() => _AskBookScreenState();
}

class _AskBookScreenState extends ConsumerState<AskBookScreen> {
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _loading = false;

  static const _quickPrompts = <String>[
    'Pengeluaran bulan ini',
    'Pengeluaran terbesar',
    'Saldo per dompet',
    'Bandingin bulan lalu',
    'Tagihan aktif',
    'Rata-rata harian',
  ];

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _ask(String rawQuestion) async {
    final question = rawQuestion.trim();
    if (question.isEmpty || _loading) return;

    _inputController.clear();
    setState(() {
      _messages.add(_ChatMessage.user(question));
      _loading = true;
    });
    _scrollToBottom();

    final answer = await ref.read(bookQueryEngineProvider).answer(question);
    if (!mounted) return;
    setState(() {
      _messages.add(_ChatMessage.assistant(answer));
      _loading = false;
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return SageHeroScaffold(
      hero: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.paper,
                    minimumSize: const Size(68, 44),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(AppIcons.chevronLeft, size: 16),
                      SizedBox(width: 4),
                      Text('Kembali'),
                    ],
                  ),
                ),
                const Expanded(
                  child: Text(
                    'Tanya Buku',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.paper,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm + 2,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.paper.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    'Offline',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.paper,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Text(
                'Tanya pengeluaran, saldo dompet, atau tagihan langsung dari data lokal.',
                style: AppTextStyles.body.copyWith(
                  color: AppColors.paper.withValues(alpha: 0.9),
                ),
              ),
            ),
          ],
        ),
      ),
      sheetBody: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.sm,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < _quickPrompts.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.sm),
                    InkWell(
                      onTap: () => _ask(_quickPrompts[i]),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: AppSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.sageTint,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          _quickPrompts[i],
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.sageInk,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xxl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(
                              color: AppColors.sageTint,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              AppIcons.messageCircle,
                              color: AppColors.sageInk,
                              size: 26,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          const Text(
                            'Mau tanya apa hari ini?',
                            style: AppTextStyles.sectionTitle,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          const Text(
                            'Pilih pertanyaan cepat di atas atau ketik sendiri, misalnya "habis berapa buat makan bulan ini?"',
                            textAlign: TextAlign.center,
                            style: AppTextStyles.body,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.sm,
                      AppSpacing.xl,
                      AppSpacing.lg,
                    ),
                    itemCount: _messages.length,
                    itemBuilder: (_, index) {
                      final msg = _messages[index];
                      if (msg.isUser) {
                        return Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            margin: const EdgeInsets.only(
                              bottom: AppSpacing.md,
                              left: 48,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: AppSpacing.md,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.charcoal,
                              borderRadius: BorderRadius.circular(
                                AppRadius.card,
                              ),
                            ),
                            child: Text(
                              msg.text!,
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.paper,
                              ),
                            ),
                          ),
                        );
                      }
                      final ans = msg.answer!;
                      return Container(
                        margin: const EdgeInsets.only(
                          bottom: AppSpacing.lg,
                          right: 16,
                        ),
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          color: AppColors.soft,
                          borderRadius: BorderRadius.circular(AppRadius.card),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ans.headline,
                              style: AppTextStyles.screenTitle.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(ans.summary, style: AppTextStyles.body),
                            if (ans.items.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.md),
                              Container(
                                decoration: BoxDecoration(
                                  color: AppColors.paper,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.input,
                                  ),
                                  border: Border.all(color: AppColors.line),
                                ),
                                child: Column(
                                  children: [
                                    for (var i = 0; i < ans.items.length; i++) ...[
                                      if (i > 0)
                                        const Divider(
                                          height: 1,
                                          color: AppColors.line,
                                        ),
                                      InkWell(
                                        onTap: ans.items[i].transactionId != null
                                            ? () => AppRoutes.pushSlide(
                                                  context,
                                                  DetailScreen(
                                                    transactionId: ans
                                                        .items[i]
                                                        .transactionId!,
                                                  ),
                                                )
                                            : null,
                                        borderRadius: BorderRadius.circular(
                                          AppRadius.input,
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.md,
                                            vertical: AppSpacing.sm + 2,
                                          ),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      ans.items[i].title,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: AppTextStyles
                                                          .sectionTitle
                                                          .copyWith(
                                                        fontSize: 13,
                                                      ),
                                                    ),
                                                    Text(
                                                      ans.items[i].subtitle,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style:
                                                          AppTextStyles.caption,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(
                                                width: AppSpacing.sm,
                                              ),
                                              Text(
                                                ans.items[i].trailing,
                                                style: AppTextStyles
                                                    .sectionTitle
                                                    .copyWith(
                                                  fontSize: 13,
                                                  color: ans.items[i]
                                                              .isPositive ==
                                                          true
                                                      ? AppColors.sageInk
                                                      : ans.items[i]
                                                                  .isPositive ==
                                                              false
                                                          ? AppColors.danger
                                                          : AppColors.ink,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              ans.engineLabel,
                              style: AppTextStyles.navLabel.copyWith(
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              decoration: const BoxDecoration(
                color: AppColors.paper,
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('ask_book_input'),
                      controller: _inputController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _ask,
                      decoration: const InputDecoration(
                        hintText: 'Tanya pengeluaran, saldo, atau tagihan...',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  InkWell(
                    key: const Key('ask_book_send'),
                    onTap: () => _ask(_inputController.text),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: const BoxDecoration(
                        color: AppColors.charcoal,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        AppIcons.send,
                        color: AppColors.paper,
                        size: 18,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatMessage {
  final bool isUser;
  final String? text;
  final BookQueryAnswer? answer;

  const _ChatMessage.user(this.text)
      : isUser = true,
        answer = null;

  const _ChatMessage.assistant(this.answer)
      : isUser = false,
        text = null;
}
