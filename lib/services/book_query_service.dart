import '../data/database/app_database.dart';
import '../shared/formatters.dart';

class BookQueryItem {
  final String title;
  final String subtitle;
  final String trailing;
  final bool? isPositive;
  final int? transactionId;

  const BookQueryItem({
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.isPositive,
    this.transactionId,
  });
}

class BookQueryAnswer {
  final String headline;
  final String summary;
  final List<BookQueryItem> items;
  final String engineLabel;

  const BookQueryAnswer({
    required this.headline,
    required this.summary,
    this.items = const [],
    this.engineLabel = 'Lokal · Offline',
  });
}

/// Pluggable interface for Tanya Buku.
/// Currently backed by [LocalBookQueryEngine] (100% offline),
/// designed so an LLM/AI engine can be plugged in later without UI changes.
abstract class BookQueryEngine {
  Future<BookQueryAnswer> answer(String question, {DateTime? now});
}

class LocalBookQueryEngine implements BookQueryEngine {
  final AppDatabase db;

  LocalBookQueryEngine(this.db);

  static const _monthNames = <String, int>{
    'januari': 1,
    'februari': 2,
    'maret': 3,
    'april': 4,
    'mei': 5,
    'juni': 6,
    'juli': 7,
    'agustus': 8,
    'september': 9,
    'oktober': 10,
    'november': 11,
    'desember': 12,
  };

  @override
  Future<BookQueryAnswer> answer(String question, {DateTime? now}) async {
    final current = now ?? DateTime.now();
    final q = question.trim().toLowerCase();
    if (q.isEmpty) {
      return const BookQueryAnswer(
        headline: 'Tanya Buku',
        summary:
            'Ketik pertanyaan tentang pengeluaran, pemasukan, saldo dompet, atau tagihanmu.',
      );
    }

    final allTx = await db.select(db.transactions).get();
    final categories = await db.select(db.categories).get();
    final wallets = await db.select(db.wallets).get();
    final bills = await db.select(db.billReminders).get();

    final catById = {for (final c in categories) c.id: c};
    final walletById = {for (final w in wallets) w.id: w};

    // 1. Tagihan / cicilan intent
    if (RegExp(r'\b(tagihan|cicilan|jatuh tempo|rutin|bill)\b').hasMatch(q)) {
      return _answerBills(bills);
    }

    // 2. Saldo / dompet intent
    final matchedWallets = wallets.where((w) {
      final wName = w.name.toLowerCase();
      final tokens = wName.split(RegExp(r'[\s()]+')).where((t) => t.length >= 3);
      return q.contains(wName) || tokens.any((t) => q.contains(t));
    }).toList();

    if (RegExp(r'\b(saldo|dompet|rekening|sisa uang)\b').hasMatch(q) ||
        (matchedWallets.isNotEmpty &&
            !RegExp(r'\b(habis|keluar|pengeluaran|belanja|masuk|pemasukan|terbesar)\b')
                .hasMatch(q))) {
      return _answerWallets(
        allTx: allTx,
        wallets: matchedWallets.isNotEmpty ? matchedWallets : wallets,
        filtered: matchedWallets.isNotEmpty,
      );
    }

    // 3. Perbandingan bulan ini vs bulan lalu
    if (RegExp(r'\b(banding|dibanding|perbandingan|vs\b|lebih boros|lebih hemat|selisih)')
        .hasMatch(q)) {
      return _answerComparison(allTx, current);
    }

    final period = _resolvePeriod(q, current);
    final periodTx = allTx
        .where(
          (t) =>
              !t.occurredAt.isBefore(period.start) &&
              t.occurredAt.isBefore(period.end),
        )
        .toList()
      ..sort((a, b) => b.occurredAt.compareTo(a.occurredAt));

    final wantsIn = RegExp(r'\b(pemasukan|masuk|gaji|terima|pendapatan)\b')
        .hasMatch(q);
    final wantsOut = RegExp(
      r'\b(pengeluaran|keluar|habis|belanja|bayar|boros|terbesar|termahal)\b',
    ).hasMatch(q);

    // 4. Rata-rata harian
    if (RegExp(r'\b(rata-rata|rata rata|per hari|harian)\b').hasMatch(q)) {
      final targetDir = wantsIn && !wantsOut ? 'in' : 'out';
      final list = periodTx.where((t) => t.direction == targetDir).toList();
      final total = list.fold<int>(0, (s, t) => s + t.amount);
      final days = period.activeDays.clamp(1, 366);
      final avg = (total / days).round();
      return BookQueryAnswer(
        headline: '${formatRupiah(avg)}/hari',
        summary:
            'Rata-rata ${targetDir == 'in' ? 'pemasukan' : 'pengeluaran'} ${period.label} dari total ${formatRupiah(total)} selama $days hari (${list.length} transaksi).',
      );
    }

    // 5. Terbesar / Top transaksi
    if (RegExp(r'\b(terbesar|paling besar|termahal|top|terbanyak)\b')
        .hasMatch(q)) {
      final targetDir = wantsIn && !wantsOut ? 'in' : 'out';
      final list = periodTx.where((t) => t.direction == targetDir).toList()
        ..sort((a, b) => b.amount.compareTo(a.amount));
      if (list.isEmpty) {
        return BookQueryAnswer(
          headline: 'Belum ada data',
          summary:
              'Belum ada ${targetDir == 'in' ? 'pemasukan' : 'pengeluaran'} di ${period.label}.',
        );
      }
      final top = list.take(5).toList();
      return BookQueryAnswer(
        headline: formatRupiah(top.first.amount),
        summary:
            '${targetDir == 'in' ? 'Pemasukan' : 'Pengeluaran'} terbesar di ${period.label} adalah ${top.first.merchant ?? catById[top.first.categoryId]?.name ?? 'Transaksi'}.',
        items: _mapTxItems(top, catById, walletById),
      );
    }

    // 6. Pencarian kategori atau keyword merchant/catatan
    final matchedCats = categories.where((c) {
      final cname = c.name.toLowerCase();
      final parts = cname.split(RegExp(r'[\s&/]+')).where((p) => p.length >= 3);
      return q.contains(cname) || parts.any((p) => q.contains(p));
    }).toList();

    final searchTokens = _extractSubjectTokens(q);
    if (matchedCats.isNotEmpty || searchTokens.isNotEmpty) {
      final catIds = matchedCats.map((c) => c.id).toSet();
      final filtered = periodTx.where((t) {
        if (wantsIn && !wantsOut && t.direction != 'in') return false;
        if (wantsOut && !wantsIn && t.direction != 'out') return false;
        if (catIds.contains(t.categoryId)) return true;
        final haystack =
            '${t.merchant ?? ''} ${t.note ?? ''} ${catById[t.categoryId]?.name ?? ''}'
                .toLowerCase();
        return searchTokens.any((tok) => haystack.contains(tok));
      }).toList();

      if (filtered.isNotEmpty) {
        final total = filtered.fold<int>(0, (s, t) => s + t.amount);
        final subjectLabel = matchedCats.isNotEmpty
            ? matchedCats.map((c) => c.name).join(', ')
            : searchTokens.join(', ');
        return BookQueryAnswer(
          headline: formatRupiah(total),
          summary:
              'Ditemukan ${filtered.length} transaksi terkait "$subjectLabel" di ${period.label}.',
          items: _mapTxItems(filtered.take(5).toList(), catById, walletById),
        );
      }
      if (matchedCats.isNotEmpty) {
        final subjectLabel = matchedCats.map((c) => c.name).join(', ');
        return BookQueryAnswer(
          headline: 'Rp 0',
          summary:
              'Tidak ada transaksi untuk kategori $subjectLabel di ${period.label}.',
        );
      }
    }

    // 7. Total pemasukan / pengeluaran / ringkasan periode
    final totalOut = periodTx
        .where((t) => t.direction == 'out')
        .fold<int>(0, (s, t) => s + t.amount);
    final totalIn = periodTx
        .where((t) => t.direction == 'in')
        .fold<int>(0, (s, t) => s + t.amount);

    if (wantsIn && !wantsOut) {
      final list = periodTx.where((t) => t.direction == 'in').toList();
      return BookQueryAnswer(
        headline: formatRupiah(totalIn, signed: true, direction: 'in'),
        summary:
            'Total pemasukan di ${period.label} dari ${list.length} transaksi.',
        items: _mapTxItems(list.take(5).toList(), catById, walletById),
      );
    }

    if (wantsOut && !wantsIn) {
      final list = periodTx.where((t) => t.direction == 'out').toList();
      return BookQueryAnswer(
        headline: formatRupiah(totalOut),
        summary:
            'Total pengeluaran di ${period.label} dari ${list.length} transaksi.',
        items: _mapTxItems(list.take(5).toList(), catById, walletById),
      );
    }

    final net = totalIn - totalOut;
    return BookQueryAnswer(
      headline: formatRupiah(net),
      summary:
          'Ringkasan ${period.label}: masuk ${formatRupiah(totalIn)}, keluar ${formatRupiah(totalOut)} (${periodTx.length} transaksi).',
      items: _mapTxItems(periodTx.take(4).toList(), catById, walletById),
    );
  }

  BookQueryAnswer _answerBills(List<BillReminder> bills) {
    final active = bills.where((b) => !b.isPaid).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    if (active.isEmpty) {
      return const BookQueryAnswer(
        headline: '0 tagihan aktif',
        summary: 'Semua tagihan rutinmu sudah lunas atau belum ada yang dicatat.',
      );
    }
    final total = active.fold<int>(0, (s, b) => s + b.amount);
    return BookQueryAnswer(
      headline: '${active.length} tagihan · ${formatRupiah(total)}',
      summary:
          'Tagihan terdekat: ${active.first.title} jatuh tempo ${formatDayTime(active.first.dueDate).split(',').first}.',
      items: active
          .take(5)
          .map(
            (b) => BookQueryItem(
              title: b.title,
              subtitle:
                  '${b.billType} · Jatuh tempo ${b.dueDate.day}/${b.dueDate.month}/${b.dueDate.year}',
              trailing: formatRupiah(b.amount),
              isPositive: false,
            ),
          )
          .toList(),
    );
  }

  BookQueryAnswer _answerWallets({
    required List<Transaction> allTx,
    required List<Wallet> wallets,
    required bool filtered,
  }) {
    final balances = <int, int>{for (final w in wallets) w.id: w.initialBalance};
    for (final tx in allTx) {
      final wid = tx.walletId;
      if (wid != null && balances.containsKey(wid)) {
        balances[wid] =
            (balances[wid] ?? 0) + (tx.direction == 'in' ? tx.amount : -tx.amount);
      }
    }
    final total = balances.values.fold<int>(0, (s, v) => s + v);
    final sortedWallets = List<Wallet>.from(wallets)
      ..sort((a, b) => (balances[b.id] ?? 0).compareTo(balances[a.id] ?? 0));
    final items = sortedWallets
        .map(
          (w) => BookQueryItem(
            title: w.name,
            subtitle: w.isDefault ? 'Dompet utama' : 'Dompet aktif',
            trailing: formatRupiah(balances[w.id] ?? 0),
            isPositive: (balances[w.id] ?? 0) >= 0,
          ),
        )
        .toList();

    return BookQueryAnswer(
      headline: formatRupiah(total),
      summary: filtered
          ? 'Total saldo pada ${wallets.map((w) => w.name).join(', ')}.'
          : 'Total saldo gabungan dari ${wallets.length} dompet aktif.',
      items: items,
    );
  }

  BookQueryAnswer _answerComparison(List<Transaction> allTx, DateTime now) {
    final thisStart = DateTime(now.year, now.month, 1);
    final nextStart = DateTime(now.year, now.month + 1, 1);
    final prevStart = DateTime(now.year, now.month - 1, 1);

    int sumOut(DateTime start, DateTime end) => allTx
        .where(
          (t) =>
              t.direction == 'out' &&
              !t.occurredAt.isBefore(start) &&
              t.occurredAt.isBefore(end),
        )
        .fold<int>(0, (s, t) => s + t.amount);

    final thisOut = sumOut(thisStart, nextStart);
    final prevOut = sumOut(prevStart, thisStart);
    final diff = thisOut - prevOut;
    final pct = prevOut > 0 ? ((diff / prevOut) * 100).round() : 0;

    final status = diff > 0
        ? 'naik ${formatRupiah(diff)} (+$pct%)'
        : diff < 0
            ? 'turun ${formatRupiah(diff.abs())} ($pct%)'
            : 'sama persis';

    return BookQueryAnswer(
      headline: diff > 0
          ? '+${formatRupiah(diff)}'
          : diff < 0
              ? '-${formatRupiah(diff.abs())}'
              : 'Rp 0',
      summary:
          'Pengeluaran ${formatMonthYear(thisStart)} (${formatRupiah(thisOut)}) $status dibanding ${formatMonthYear(prevStart)} (${formatRupiah(prevOut)}).',
      items: [
        BookQueryItem(
          title: formatMonthYear(thisStart),
          subtitle: 'Bulan ini',
          trailing: formatRupiah(thisOut),
          isPositive: false,
        ),
        BookQueryItem(
          title: formatMonthYear(prevStart),
          subtitle: 'Bulan lalu',
          trailing: formatRupiah(prevOut),
          isPositive: false,
        ),
      ],
    );
  }

  List<BookQueryItem> _mapTxItems(
    List<Transaction> txs,
    Map<int, Category> catById,
    Map<int, Wallet> walletById,
  ) {
    return txs.map((t) {
      final cat = catById[t.categoryId]?.name ?? 'Lainnya';
      final wallet = walletById[t.walletId]?.name ?? 'Tunai (Cash)';
      return BookQueryItem(
        title: t.merchant?.trim().isNotEmpty == true ? t.merchant!.trim() : cat,
        subtitle: '$cat · $wallet · ${formatDayTime(t.occurredAt)}',
        trailing: formatRupiah(t.amount, signed: true, direction: t.direction),
        isPositive: t.direction == 'in',
        transactionId: t.id,
      );
    }).toList();
  }

  _QueryPeriod _resolvePeriod(String q, DateTime now) {
    final todayStart = DateTime(now.year, now.month, now.day);
    if (q.contains('hari ini')) {
      return _QueryPeriod(
        label: 'hari ini',
        start: todayStart,
        end: todayStart.add(const Duration(days: 1)),
        activeDays: 1,
      );
    }
    if (q.contains('kemarin') && !q.contains('bulan kemarin')) {
      final y = todayStart.subtract(const Duration(days: 1));
      return _QueryPeriod(
        label: 'kemarin',
        start: y,
        end: todayStart,
        activeDays: 1,
      );
    }
    if (q.contains('minggu ini') || q.contains('7 hari')) {
      final start = todayStart.subtract(const Duration(days: 6));
      return _QueryPeriod(
        label: '7 hari terakhir',
        start: start,
        end: todayStart.add(const Duration(days: 1)),
        activeDays: 7,
      );
    }
    if (q.contains('bulan lalu') || q.contains('bulan kemarin')) {
      final start = DateTime(now.year, now.month - 1, 1);
      final end = DateTime(now.year, now.month, 1);
      final days = end.difference(start).inDays;
      return _QueryPeriod(
        label: formatMonthYear(start),
        start: start,
        end: end,
        activeDays: days,
      );
    }
    if (q.contains('tahun ini')) {
      final start = DateTime(now.year, 1, 1);
      final end = DateTime(now.year + 1, 1, 1);
      return _QueryPeriod(
        label: 'tahun ${now.year}',
        start: start,
        end: end,
        activeDays: now.difference(start).inDays + 1,
      );
    }
    for (final entry in _monthNames.entries) {
      if (q.contains(entry.key)) {
        final start = DateTime(now.year, entry.value, 1);
        final end = DateTime(now.year, entry.value + 1, 1);
        final days = end.difference(start).inDays;
        return _QueryPeriod(
          label: formatMonthYear(start),
          start: start,
          end: end,
          activeDays: days,
        );
      }
    }
    final start = DateTime(now.year, now.month, 1);
    final end = DateTime(now.year, now.month + 1, 1);
    return _QueryPeriod(
      label: formatMonthYear(start),
      start: start,
      end: end,
      activeDays: now.day,
    );
  }

  static const _stopWords = <String>{
    'berapa', 'total', 'semua', 'bulan', 'ini', 'lalu', 'kemarin', 'hari',
    'minggu', 'tahun', 'habis', 'buat', 'untuk', 'yang', 'apa', 'aja', 'saja',
    'pengeluaran', 'pemasukan', 'keluar', 'masuk', 'transaksi', 'uang', 'gue',
    'aku', 'saya', 'cek', 'lihat', 'tampilkan', 'cari', 'dari', 'dan', 'atau',
    'di', 'ke', 'pada', 'dengan', 'terbanyak', 'terbesar', 'paling', 'besar',
    'januari', 'februari', 'maret', 'april', 'mei', 'juni', 'juli', 'agustus',
    'september', 'oktober', 'november', 'desember',
  };

  List<String> _extractSubjectTokens(String q) {
    return q
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.length >= 3 && !_stopWords.contains(w))
        .toList();
  }
}

class _QueryPeriod {
  final String label;
  final DateTime start;
  final DateTime end;
  final int activeDays;

  const _QueryPeriod({
    required this.label,
    required this.start,
    required this.end,
    required this.activeDays,
  });
}
