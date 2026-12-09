import 'package:flutter/material.dart';

/// Komponen visual Modul 5 yang mengikuti desain Figma ShareSpace
/// (FinalTermDesign): kartu putih bergaris tipis, label eyebrow kapital,
/// pill status berwarna, dan tombol pill hijau/lime.
class ReviewColors {
  const ReviewColors._();

  static const star = Color(0xFFEAB308);
  static const starEmpty = Color(0xFFC5D0BE);
  static const tile = Color(0xFFF3F4EE);
  static const deepGreen = Color(0xFF1E4D38);

  static const pendingFg = Color(0xFFB45309);
  static const pendingBg = Color(0xFFFEF3C7);
  static const pendingDot = Color(0xFFD97706);
  static const reviewingFg = Color(0xFF1D4ED8);
  static const reviewingBg = Color(0xFFDBEAFE);
  static const reviewingDot = Color(0xFF2563EB);
  static const doneFg = Color(0xFF4B5563);
  static const doneBg = Color(0xFFECEEE6);
  static const doneDot = Color(0xFF6B7280);
  static const rejectedFg = Color(0xFFB91C1C);
  static const rejectedBg = Color(0xFFFEE2E2);
  static const rejectedDot = Color(0xFFDC2626);
}

/// Warna (teks, latar, titik) pill untuk status laporan dari server.
({Color fg, Color bg, Color dot}) reportStatusStyle(String status) =>
    switch (status) {
      'pending' => (
        fg: ReviewColors.pendingFg,
        bg: ReviewColors.pendingBg,
        dot: ReviewColors.pendingDot,
      ),
      'reviewing' => (
        fg: ReviewColors.reviewingFg,
        bg: ReviewColors.reviewingBg,
        dot: ReviewColors.reviewingDot,
      ),
      'rejected' => (
        fg: ReviewColors.rejectedFg,
        bg: ReviewColors.rejectedBg,
        dot: ReviewColors.rejectedDot,
      ),
      _ => (
        fg: ReviewColors.doneFg,
        bg: ReviewColors.doneBg,
        dot: ReviewColors.doneDot,
      ),
    };

/// Kartu putih dengan garis tipis dan sudut 14 px.
class ReviewPanel extends StatelessWidget {
  const ReviewPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(14);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: color ?? scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: scheme.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Label kecil kapital berwarna hijau di atas judul bagian.
class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.center = false});

  final String text;
  final bool center;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      textAlign: center ? TextAlign.center : TextAlign.start,
      style: TextStyle(
        color: Theme.of(context).colorScheme.primary,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    );
  }
}

/// Eyebrow + judul bagian, dengan widget opsional di kanan.
class SectionHeading extends StatelessWidget {
  const SectionHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(eyebrow),
                const SizedBox(height: 2),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Pill status dengan titik berwarna, mis. "● Menunggu".
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    required this.dot,
  });

  factory StatusPill.report(String status, String label) {
    final style = reportStatusStyle(status);
    return StatusPill(
      label: label,
      foreground: style.fg,
      background: style.bg,
      dot: style.dot,
    );
  }

  final String label;
  final Color foreground;
  final Color background;
  final Color dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: foreground,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pilihan bergaya pill di dalam wadah putih (Kutulis/Kuterima, jenis target).
class PillToggle<T> extends StatelessWidget {
  const PillToggle({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<(T, String)> options;
  final T selected;

  /// `null` membuat pilihan tidak dapat diubah.
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outline),
      ),
      child: Row(
        children: [
          for (final (value, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                child: Material(
                  color: value == selected
                      ? scheme.primary
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: onChanged == null ? null : () => onChanged!(value),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: value == selected
                              ? scheme.onPrimary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Avatar bulat hijau tua berisi inisial username.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({super.key, required this.name, this.radius = 26});

  final String name;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final letters = name
        .split(RegExp(r'[\s._-]+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part.characters.first.toUpperCase())
        .join();
    return CircleAvatar(
      radius: radius,
      backgroundColor: ReviewColors.deepGreen,
      child: Text(
        letters.isEmpty ? '?' : letters,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.62,
        ),
      ),
    );
  }
}

/// Kotak ikon krem untuk thumbnail transaksi.
class IconTile extends StatelessWidget {
  const IconTile({super.key, required this.icon, this.size = 48});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: ReviewColors.tile,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: Theme.of(context).colorScheme.primary),
    );
  }
}

/// Label tebal kecil di atas kolom isian formulir.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, top: 4),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Dekorasi kolom isian: putih, sudut 14 px, garis tipis.
InputDecoration reviewInputDecoration(
  BuildContext context, {
  String? hintText,
  String? helperText,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) {
  final scheme = Theme.of(context).colorScheme;
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color),
  );
  return InputDecoration(
    hintText: hintText,
    helperText: helperText,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: scheme.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: border(scheme.outline),
    enabledBorder: border(scheme.outline),
    focusedBorder: border(scheme.primary),
  );
}

/// Tombol utama hijau penuh lebar (Kirim Ulasan, Kirim Laporan).
ButtonStyle reviewPrimaryStyle(BuildContext context) => FilledButton.styleFrom(
  minimumSize: const Size.fromHeight(52),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
);

/// Tombol pill lime dengan teks hijau tua (Beri Ulasan).
ButtonStyle reviewLimeStyle(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return FilledButton.styleFrom(
    backgroundColor: scheme.secondary,
    foregroundColor: scheme.onSecondary,
    minimumSize: const Size(0, 40),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
  );
}

/// Tombol garis putih penuh lebar (Muat lebih banyak, Ubah Laporan).
ButtonStyle reviewOutlinedStyle(BuildContext context, {Color? color}) {
  final scheme = Theme.of(context).colorScheme;
  return OutlinedButton.styleFrom(
    minimumSize: const Size.fromHeight(48),
    backgroundColor: scheme.surface,
    foregroundColor: color ?? scheme.onSurface,
    side: BorderSide(color: color?.withValues(alpha: 0.5) ?? scheme.outline),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    textStyle: const TextStyle(fontWeight: FontWeight.w700),
  );
}

/// Waktu relatif singkat, mis. "1 jam lalu" atau "2 pekan lalu".
String formatRelative(DateTime? value, {DateTime? now}) {
  if (value == null) return '';
  final diff = (now ?? DateTime.now()).difference(value);
  if (diff.inMinutes < 1) return 'Baru saja';
  if (diff.inHours < 1) return '${diff.inMinutes} menit lalu';
  if (diff.inDays < 1) return '${diff.inHours} jam lalu';
  if (diff.inDays < 7) return '${diff.inDays} hari lalu';
  if (diff.inDays < 30) return '${diff.inDays ~/ 7} pekan lalu';
  if (diff.inDays < 365) return '${diff.inDays ~/ 30} bulan lalu';
  return '${diff.inDays ~/ 365} tahun lalu';
}

/// Penanda pendek dari UUID, mis. "#3F2A9C1B".
String shortId(String id) {
  final clean = id.replaceAll('-', '');
  final head = clean.length > 8 ? clean.substring(0, 8) : clean;
  return '#${head.toUpperCase()}';
}
