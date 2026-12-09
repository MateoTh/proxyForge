import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/crop_frame.dart';
import '../../domain/design_library.dart';
import '../../domain/models/design.dart';
import '../cubit/forge_cubit.dart';
import '../cubit/forge_state.dart';
import '../forge_keys.dart';
import '../formats.dart';
import '../theme/forge_colors.dart';
import '../theme/forge_icons.dart';
import '../theme/forge_radius.dart';
import '../theme/forge_shadow.dart';
import '../theme/forge_text.dart';
import 'card_tile.dart' show ThumbnailImage;
import 'forge_buttons.dart';

/// Bouton « Mes designs » de l'Aperçu (maquette C) : icône + nombre mono,
/// libellé en infobulle — la barre de résumé à sa gauche garde sa largeur
/// (écart consigné dans FT-077).
class DesignsButton extends StatelessWidget {
  const DesignsButton({
    super.key,
    required this.count,
    required this.onPressed,
    this.height = 32,
  });

  final double height;
  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Tooltip(
      message: designsTitle,
      decoration: BoxDecoration(
        color: c.tip,
        boxShadow: ForgeShadow.of(Theme.of(context).brightness),
      ),
      textStyle: ForgeText.ui(12, color: c.tipFg),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      child: SizedBox(
        height: height,
        child: OutlinedButton(
          key: ForgeKeys.designsButton,
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            minimumSize: Size.zero,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            backgroundColor: c.sf,
            side: BorderSide(color: c.bd),
            shape: const RoundedRectangleBorder(),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Icon(ForgeIcons.images, size: 16, color: c.fg2),
              Text('$count', style: ForgeText.mono(12, color: c.fg3)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Message d'erreur de Mes designs (copy fixée le 2026-11-04), au-dessus du
/// pied, fermé d'un clic.
class NoticeBanner extends StatelessWidget {
  const NoticeBanner({
    super.key,
    required this.notice,
    required this.onDismiss,
  });

  final DesignNotice notice;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Material(
      color: c.tip,
      child: Container(
        height: 40,
        padding: const EdgeInsets.only(left: 14, right: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            Icon(ForgeIcons.alert, size: 16, color: c.wa),
            Text(
              designNoticeLabel(notice),
              style: ForgeText.ui(13, color: c.tipFg),
            ),
            IconButton(
              iconSize: 16,
              color: c.tipFg,
              icon: const Icon(ForgeIcons.x),
              onPressed: onDismiss,
            ),
          ],
        ),
      ),
    );
  }
}

/// Le cadre 63:88 sur l'image (maquette F « Cadre de cadrage ») : cadre fixe,
/// image dessous ; glisser déplace, la molette zoome. Trait plein = coupe,
/// pointillé = marge de sécurité de 3 mm, hors cadre assombri.
class CropCanvas extends StatelessWidget {
  const CropCanvas({
    super.key,
    required this.sourcePath,
    required this.frame,
    required this.thumbnailImage,
    required this.onChanged,
    this.width = 280,
    this.pinch = false,
  });

  /// Mobile : pincer zoome, glisser déplace (un seul geste « scale »).
  final bool pinch;

  final String sourcePath;
  final CropFrame frame;
  final ThumbnailImage thumbnailImage;
  final ValueChanged<CropFrame> onChanged;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final height = width / CropFrame.ratio;
    final r = frame.rect;
    final scale = width / r.width;
    final margin = 24.0;
    return Listener(
      onPointerSignal: (event) {
        if (event is PointerScrollEvent) {
          final step = event.scrollDelta.dy < 0 ? 1.1 : 1 / 1.1;
          onChanged(frame.zoomed(frame.zoom * step));
        }
      },
      child: GestureDetector(
        onPanUpdate: pinch
            ? null
            : (d) => onChanged(
                frame.panned(
                  (-d.delta.dx / scale).round(),
                  (-d.delta.dy / scale).round(),
                ),
              ),
        onScaleUpdate: !pinch
            ? null
            : (d) => onChanged(
                (d.scale == 1 ? frame : frame.zoomed(frame.zoom * d.scale))
                    .panned(
                      (-d.focalPointDelta.dx / scale).round(),
                      (-d.focalPointDelta.dy / scale).round(),
                    ),
              ),
        child: SizedBox(
          width: width + margin * 2,
          height: height + margin * 2,
          child: ClipRect(
            child: Stack(
              children: [
                Positioned(
                  left: margin - r.left * scale,
                  top: margin - r.top * scale,
                  width: frame.image.width * scale,
                  height: frame.image.height * scale,
                  child: Image(
                    image: thumbnailImage(Uri.file(sourcePath)),
                    fit: BoxFit.fill,
                    errorBuilder: (_, _, _) => ColoredBox(color: c.sf2),
                  ),
                ),
                Positioned.fill(
                  child: CustomPaint(
                    painter: _CropPainter(
                      margin: margin,
                      scrim: c.scrim,
                      cut: c.paper,
                      safe: c.paper.withValues(alpha: .8),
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

class _CropPainter extends CustomPainter {
  const _CropPainter({
    required this.margin,
    required this.scrim,
    required this.cut,
    required this.safe,
  });

  final double margin;
  final Color scrim;
  final Color cut;
  final Color safe;

  @override
  void paint(Canvas canvas, Size size) {
    final card = Rect.fromLTWH(
      margin,
      margin,
      size.width - margin * 2,
      size.height - margin * 2,
    );
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRect(card),
      ),
      Paint()..color = scrim,
    );
    canvas.drawRect(
      card,
      Paint()
        ..color = cut
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    // 3 mm sur 63 mm de large.
    final inset = card.width * 3 / 63;
    final path = Path()..addRect(card.deflate(inset));
    final dash = Paint()
      ..color = safe
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, d + 4), dash);
      }
    }
  }

  @override
  bool shouldRepaint(_CropPainter old) => old.margin != margin;
}

/// Dialogue « Cadrer l'image » (maquette A2) : image à gauche, colonne
/// « Pour » / nom / statut à droite ; onglets Recto · Verso pour une double
/// face. La confirmation rend l'erreur de nom éventuelle.
class CropDialog extends StatefulWidget {
  const CropDialog({
    super.key,
    required this.session,
    required this.thumbnailImage,
    required this.upscale,
    required this.onChanged,
    required this.onConfirm,
    required this.onCancel,
    required this.onPickBack,
  });

  final CropSession session;
  final ThumbnailImage thumbnailImage;

  /// L'upscale suivra (statut « L'upscale ×2 fera le reste »).
  final bool upscale;
  final void Function(CropFrame frame, {bool back}) onChanged;
  final Future<DesignNameError?> Function(String name) onConfirm;
  final VoidCallback onCancel;
  final VoidCallback onPickBack;

  @override
  State<CropDialog> createState() => _CropDialogState();
}

class _CropDialogState extends State<CropDialog> {
  late final _name = TextEditingController(text: widget.session.suggestedName);
  bool _back = false;
  DesignNameError? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final error = await widget.onConfirm(_name.text);
    if (mounted) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final s = widget.session;
    final side = _back ? s.back : null;
    final frame = _back ? side?.frame : s.frame;
    // FT-091 : rayon 0 et l'ombre Forge (le dialogue flotte).
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: ForgeShadow.of(Theme.of(context).brightness),
      ),
      child: Material(
        color: c.sf,
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 760,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 52,
                padding: const EdgeInsets.only(left: 24, right: 12),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.bd)),
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    Text(
                      cropTitle,
                      style: ForgeText.ui(
                        16,
                        color: c.fg1,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        cropSubtitle(
                          s.fileName,
                          s.frame.image.width,
                          s.frame.image.height,
                        ),
                        overflow: TextOverflow.ellipsis,
                        style: ForgeText.mono(12, color: c.fg3),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      iconSize: 18,
                      color: c.fg3,
                      icon: const Icon(ForgeIcons.x),
                      onPressed: widget.onCancel,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 24,
                  children: [
                    Column(
                      spacing: 10,
                      children: [
                        if (s.dfc)
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(
                                value: false,
                                label: Text(cropFrontTab),
                              ),
                              ButtonSegment(
                                value: true,
                                label: Text(cropBackTab),
                              ),
                            ],
                            selected: {_back},
                            showSelectedIcon: false,
                            onSelectionChanged: (v) =>
                                setState(() => _back = v.first),
                          ),
                        if (frame != null)
                          CropCanvas(
                            sourcePath: side?.sourcePath ?? s.sourcePath,
                            frame: frame,
                            thumbnailImage: widget.thumbnailImage,
                            width: s.dfc ? 230 : 260,
                            onChanged: (f) => widget.onChanged(f, back: _back),
                          )
                        else
                          _BackPlaceholder(
                            cardName: s.cardName,
                            code: s.code,
                            onPick: widget.onPickBack,
                          ),
                        if (frame != null)
                          _ZoomRow(
                            frame: frame,
                            onChanged: (f) => widget.onChanged(f, back: _back),
                          ),
                      ],
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 8,
                        children: [
                          Text(
                            cropForLabel,
                            style: ForgeText.ui(12, color: c.fg4),
                          ),
                          Text(
                            s.cardName,
                            style: ForgeText.ui(
                              14,
                              color: c.fg1,
                              weight: FontWeight.w700,
                            ),
                          ),
                          if (s.code.isNotEmpty)
                            Text(
                              s.code,
                              style: ForgeText.mono(12, color: c.fg3),
                            ),
                          const SizedBox(height: 8),
                          Text(
                            cropNameLabel,
                            style: ForgeText.ui(12, color: c.fg4),
                          ),
                          TextField(
                            key: ForgeKeys.cropName,
                            controller: _name,
                            enabled: s.replacing == null,
                            style: ForgeText.ui(14, color: c.fg1),
                            decoration: InputDecoration(
                              isDense: true,
                              errorText: _error == null
                                  ? null
                                  : designNameErrorLabel(_error!),
                            ),
                          ),
                          const SizedBox(height: 8),
                          _CropStatusRow(
                            frame: s.frame,
                            upscale: widget.upscale,
                          ),
                          const SizedBox(height: 8),
                          _Legend(
                            solid: true,
                            text: cropCutLegend,
                            color: c.fg3,
                          ),
                          _Legend(
                            solid: false,
                            text: cropSafeLegend,
                            color: c.fg3,
                          ),
                          Text(
                            cropDesktopHint,
                            style: ForgeText.ui(12, color: c.fg4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.bd)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  spacing: 10,
                  children: [
                    ForgeSecondaryButton(
                      key: ForgeKeys.cropCancel,
                      label: cropCancelLabel,
                      height: 36,
                      horizontalPadding: 16,
                      onPressed: widget.onCancel,
                    ),
                    ForgePrimaryButton(
                      key: ForgeKeys.cropConfirm,
                      label: cropConfirmLabel(s.applyTo),
                      icon: ForgeIcons.check,
                      onPressed: _confirm,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ZoomRow extends StatelessWidget {
  const _ZoomRow({required this.frame, required this.onChanged});

  final CropFrame frame;
  final ValueChanged<CropFrame> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Text(cropZoomLabel, style: ForgeText.ui(12, color: c.fg3)),
        IconButton(
          iconSize: 16,
          icon: const Icon(ForgeIcons.minus),
          onPressed: frame.zoom > 1
              ? () => onChanged(frame.zoomed(frame.zoom / 1.25))
              : null,
        ),
        Text(
          '${(frame.zoom * 100).round()} %',
          style: ForgeText.mono(12, color: c.fg1),
        ),
        IconButton(
          iconSize: 16,
          icon: const Icon(ForgeIcons.plus),
          onPressed: frame.zoom < CropFrame.maxZoom
              ? () => onChanged(frame.zoomed(frame.zoom * 1.25))
              : null,
        ),
        TextButton(
          onPressed: () => onChanged(frame.zoomed(1)),
          child: Text(cropFitLabel, style: ForgeText.ui(12, color: c.fg1)),
        ),
      ],
    );
  }
}

/// Statut du cadrage : icône `ok` ou `wa`, puis le texte.
class _CropStatusRow extends StatelessWidget {
  const _CropStatusRow({required this.frame, required this.upscale});

  final CropFrame frame;
  final bool upscale;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Icon(
          frame.isSmall ? ForgeIcons.alert : ForgeIcons.checkCircle,
          size: 16,
          color: frame.isSmall ? c.wa : c.ok,
        ),
        Expanded(
          child: Text(
            cropStatus(frame, upscale: upscale),
            style: ForgeText.ui(12.5, color: c.fg2),
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.solid, required this.text, required this.color});

  final bool solid;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Row(
      spacing: 8,
      children: [
        Container(
          width: 18,
          height: 0,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(
                color: solid ? c.fg2 : c.fg4,
                width: solid ? 1.5 : 1,
              ),
            ),
          ),
        ),
        Expanded(
          child: Text(text, style: ForgeText.ui(12, color: color)),
        ),
      ],
    );
  }
}

/// Onglet Verso sans image : choisir un fichier ; facultatif.
class _BackPlaceholder extends StatelessWidget {
  const _BackPlaceholder({
    required this.cardName,
    required this.code,
    required this.onPick,
  });

  final String cardName;
  final String code;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return Container(
      width: 278,
      height: 380,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.sf2,
        border: Border.all(color: c.bd),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 12,
        children: [
          Icon(ForgeIcons.upload, size: 22, color: c.fg1),
          Text(
            cropBackDrop(cardName),
            textAlign: TextAlign.center,
            style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w700),
          ),
          ForgeSecondaryButton(
            key: ForgeKeys.cropBackPick,
            label: cropPickFile,
            icon: ForgeIcons.folder,
            onPressed: onPick,
          ),
          Text(
            cropBackNote(code),
            textAlign: TextAlign.center,
            style: ForgeText.ui(12, color: c.fg3),
          ),
        ],
      ),
    );
  }
}

/// Dialogue « Mes designs » (maquette C) : les images de cartes rangées par
/// carte, leur usage dans le deck ouvert, et un menu par design.
class DesignsDialog extends StatelessWidget {
  const DesignsDialog({
    super.key,
    required this.thumbnailImage,
    this.sheet = false,
  });

  final ThumbnailImage thumbnailImage;

  /// Mobile : contenu d'une feuille du bas plutôt qu'un dialogue.
  final bool sheet;

  /// Feuille « Mes designs » (mobile).
  static Future<void> showSheet(
    BuildContext context,
    ThumbnailImage thumbnails,
  ) {
    final cubit = context.read<ForgeCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: ForgeColors.of(context).sf,
      shape: const RoundedRectangleBorder(),
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: SafeArea(
          child: DesignsDialog(thumbnailImage: thumbnails, sheet: true),
        ),
      ),
    );
  }

  static Future<void> show(BuildContext context, ThumbnailImage thumbnails) {
    final cubit = context.read<ForgeCubit>();
    return showDialog<void>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: DesignsDialog(thumbnailImage: thumbnails),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return BlocBuilder<ForgeCubit, ForgeState>(
      builder: (context, state) {
        final preview = state.preview;
        final designs = preview?.designs.designs ?? const <Design>[];
        final byCard = <String, List<Design>>{};
        for (final d in designs) {
          byCard.putIfAbsent(d.cardName, () => []).add(d);
        }
        final cards = byCard.keys.toList()..sort();
        final content = ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: sheet ? MediaQuery.sizeOf(context).height * .8 : 560,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 52,
                padding: const EdgeInsets.only(left: 24, right: 12),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: c.bd)),
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    Text(
                      designsTitle,
                      style: ForgeText.ui(
                        16,
                        color: c.fg1,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${designs.length}',
                      style: ForgeText.mono(12, color: c.fg3),
                    ),
                    const Spacer(),
                    IconButton(
                      iconSize: 18,
                      color: c.fg3,
                      icon: const Icon(ForgeIcons.x),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              if (designs.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    spacing: 10,
                    children: [
                      Icon(ForgeIcons.images, size: 28, color: c.fg4),
                      Text(
                        designsEmptyTitle,
                        style: ForgeText.ui(
                          14,
                          color: c.fg1,
                          weight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        designsEmptyText,
                        textAlign: TextAlign.center,
                        style: ForgeText.ui(13, color: c.fg3),
                      ),
                    ],
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                    children: [
                      Text(
                        designsCardsGroup,
                        style: ForgeText.ui(
                          11,
                          color: c.fg4,
                          weight: FontWeight.w700,
                        ),
                      ),
                      for (final card in cards) ...[
                        Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 6),
                          child: Text(
                            card,
                            style: ForgeText.ui(
                              13,
                              color: c.fg2,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        for (final d in byCard[card]!)
                          DesignRow(
                            design: d,
                            usage: preview?.designUsage(d) ?? 0,
                            thumbnailImage: thumbnailImage,
                          ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
        if (sheet) return content;
        return Dialog(
          backgroundColor: c.sf,
          shape: const RoundedRectangleBorder(),
          child: content,
        );
      },
    );
  }
}

/// Une ligne de Mes designs (maquette F « Ligne de bibliothèque ») :
/// vignette, nom, dimensions, usage, menu Renommer · Remplacer · Supprimer.
class DesignRow extends StatelessWidget {
  const DesignRow({
    super.key,
    required this.design,
    required this.usage,
    required this.thumbnailImage,
  });

  final Design design;
  final int usage;
  final ThumbnailImage thumbnailImage;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final cubit = context.read<ForgeCubit>();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        spacing: 12,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(ForgeRadius.card),
            child: SizedBox(
              width: 40,
              height: 56,
              child: Image(
                image: thumbnailImage(Uri.file(design.frontPath)),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(color: c.sf2),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  design.name,
                  style: ForgeText.ui(
                    13,
                    color: c.fg1,
                    weight: FontWeight.w700,
                  ),
                ),
                Text('${design.size}', style: ForgeText.mono(12, color: c.fg4)),
              ],
            ),
          ),
          Text(
            designUsageLabel(usage),
            style: ForgeText.ui(12, color: usage > 0 ? c.fg1 : c.fg3),
          ),
          PopupMenuButton<String>(
            key: ForgeKeys.designMenu(design.id),
            icon: Icon(ForgeIcons.more, size: 18, color: c.fg3),
            onSelected: (action) => switch (action) {
              'rename' => _rename(context, cubit),
              'replace' => _replace(context, cubit),
              _ => _delete(context, cubit),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'rename', child: Text(designRenameLabel)),
              PopupMenuItem(value: 'replace', child: Text(designReplaceLabel)),
              PopupMenuItem(value: 'delete', child: Text(designDeleteLabel)),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _rename(BuildContext context, ForgeCubit cubit) async {
    final controller = TextEditingController(text: design.name);
    await showDialog<void>(
      context: context,
      builder: (dialog) {
        DesignNameError? error;
        return StatefulBuilder(
          builder: (dialog, setState) => AlertDialog(
            title: const Text(designRenameLabel),
            content: TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                errorText: error == null ? null : designNameErrorLabel(error!),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialog).pop(),
                child: const Text(cropCancelLabel),
              ),
              FilledButton(
                onPressed: () async {
                  final e = await cubit.renameDesign(design, controller.text);
                  if (!dialog.mounted) return;
                  if (e == null) {
                    Navigator.of(dialog).pop();
                  } else {
                    setState(() => error = e);
                  }
                },
                child: const Text(designRenameLabel),
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
  }

  Future<void> _replace(BuildContext context, ForgeCubit cubit) async {
    Navigator.of(context).pop();
    await cubit.pickReplacementImage(design);
  }

  Future<void> _delete(BuildContext context, ForgeCubit cubit) async {
    final code =
        cubit.state.preview?.cards
            .where((c) => c.design?.id == design.id)
            .firstOrNull
            ?.code ??
        '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(deleteDesignTitle(design.name)),
        content: Text(deleteDesignBody(design, usage: usage, code: code)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text(cropCancelLabel),
          ),
          ForgeDestructiveButton(
            label: designDeleteLabel,
            onPressed: () => Navigator.of(dialog).pop(true),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await cubit.deleteDesign(design);
  }
}
