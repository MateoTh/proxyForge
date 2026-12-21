import '../../../../l10n/app_strings.dart';

import 'dart:math' as math;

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
import 'forge_chip.dart';
import 'forge_segmented.dart';
import 'game_scope.dart';
import 'card_format_scope.dart';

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
      message: AppStrings.of(context).designsTitle,
      decoration: BoxDecoration(
        color: c.tip,
        boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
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
              AppStrings.of(context).designNoticeLabel(notice),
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
    final height = width / frame.ratio;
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
                      // FT-118 : 3 mm à l'échelle de la carte du jeu.
                      safeInset: 3 / CardFormatScope.of(context).widthMm,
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
    required this.safeInset,
    required this.scrim,
    required this.cut,
    required this.safe,
  });

  final double margin;

  /// Marge de sécurité, en fraction de la largeur de la carte.
  final double safeInset;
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
    final inset = card.width * safeInset;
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
  bool shouldRepaint(_CropPainter old) =>
      old.margin != margin || old.safeInset != safeInset;
}

/// Dialogue « Cadrer l'image » (FT-099, M2) : image à gauche, nom, zoom et
/// statut à droite ; Recto · Verso pour une double face. La confirmation
/// rend l'erreur de nom éventuelle.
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
    final small = s.frame.isSmall;
    // FT-099 (M2) : 700 × 500, filet `fg1`, ombre Forge ; image à gauche,
    // nom, zoom et statut à droite.
    return Container(
      width: 700,
      height: 500,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.fg1),
        boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 54,
              padding: const EdgeInsets.only(left: 24, right: 10),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: c.bd)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      AppStrings.of(context).cropTitle,
                      style: ForgeText.ui(
                        ForgeSize.title,
                        color: c.fg1,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox.square(
                    dimension: 32,
                    child: IconButton(
                      padding: EdgeInsets.zero,
                      style: IconButton.styleFrom(
                        shape: const RoundedRectangleBorder(),
                      ),
                      icon: Icon(ForgeIcons.x, size: 18, color: c.fg1),
                      onPressed: widget.onCancel,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 340,
                    color: c.bg,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 10,
                      children: [
                        // Règle 1 : recto / verso d'une double face.
                        if (s.dfc)
                          ForgeSegmented<bool>(
                            values: const [false, true],
                            selected: _back,
                            label: (b) => b
                                ? AppStrings.of(context).cropBackTab
                                : AppStrings.of(context).cropFrontTab,
                            height: 28,
                            onChanged: (b) => setState(() => _back = b),
                          ),
                        if (frame != null)
                          CropCanvas(
                            sourcePath: side?.sourcePath ?? s.sourcePath,
                            frame: frame,
                            thumbnailImage: widget.thumbnailImage,
                            width: s.dfc ? 196 : 216,
                            onChanged: (f) => widget.onChanged(f, back: _back),
                          )
                        else
                          _BackPlaceholder(
                            cardName: s.cardName,
                            code: s.code,
                            onPick: widget.onPickBack,
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    // Défile si le statut et l'aide prennent plus de place
                    // que prévu (texte agrandi).
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 12,
                        children: [
                          Text(
                            AppStrings.of(context).cropNameLabel,
                            style: ForgeText.ui(
                              ForgeSize.body,
                              color: c.fg1,
                              weight: FontWeight.w700,
                            ),
                          ),
                          Transform.translate(
                            offset: const Offset(0, -6),
                            child: TextField(
                              key: ForgeKeys.cropName,
                              controller: _name,
                              enabled: s.replacing == null,
                              style: ForgeText.ui(ForgeSize.body, color: c.fg1),
                              decoration: InputDecoration(
                                isDense: true,
                                errorText: _error == null
                                    ? null
                                    : AppStrings.of(context)
                                          .designNameErrorLabel(_error!),
                              ),
                            ),
                          ),
                          Text(
                            AppStrings.of(context).cropFileLine(
                              s.fileName,
                              s.frame.image.width,
                              s.frame.image.height,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ForgeText.mono(
                              ForgeSize.caption,
                              color: c.fg3,
                            ),
                          ),
                          Container(
                            height: 1,
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            color: c.bd,
                          ),
                          if (frame != null) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    AppStrings.of(context).cropZoomLabel,
                                    style: ForgeText.ui(
                                      ForgeSize.body,
                                      color: c.fg1,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  AppStrings.of(context).percentText(
                                    '${(frame.zoom * 100).round()}',
                                  ),
                                  style: ForgeText.mono(
                                    ForgeSize.caption,
                                    color: c.fg1,
                                  ),
                                ),
                              ],
                            ),
                            _ZoomSlider(
                              frame: frame,
                              onChanged: (f) =>
                                  widget.onChanged(f, back: _back),
                            ),
                          ],
                          Text(
                            AppStrings.of(context).cropDragHint,
                            style: ForgeText.ui(
                              ForgeSize.caption,
                              color: c.fg3,
                              height: 1.5,
                            ),
                          ),
                          // Statut FT-077 (seuils et phrases inchangés).
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: c.sf2,
                              border: Border(
                                left: BorderSide(
                                  color: small ? c.wa : c.ok,
                                  width: 3,
                                ),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              spacing: 8,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Icon(
                                    small
                                        ? ForgeIcons.alert
                                        : ForgeIcons.checkCircle,
                                    size: 14,
                                    color: small ? c.wa : c.ok,
                                  ),
                                ),
                                Expanded(
                                  child: Text(
                                    AppStrings.of(context).cropStatus(
                                      s.frame,
                                      upscale: widget.upscale,
                                      format: CardFormatScope.of(context),
                                    ),
                                    style: ForgeText.ui(
                                      ForgeSize.caption,
                                      color: c.fg1,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 68,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.bd)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 10,
                children: [
                  ForgeSecondaryButton.screen(
                    key: ForgeKeys.cropCancel,
                    label: AppStrings.of(context).cropCancelLabel,
                    onPressed: widget.onCancel,
                  ),
                  ForgePrimaryButton.screen(
                    key: ForgeKeys.cropConfirm,
                    label: AppStrings.of(context).cropConfirmLabel(s.applyTo),
                    onPressed: _confirm,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// FT-099 (M2) : curseur de zoom de 100 % à ×[CropFrame.maxZoom], échelle
/// logarithmique ; piste 2 `bd`, poignée carrée 16 `paper` filet 2 `fg1`.
class _ZoomSlider extends StatelessWidget {
  const _ZoomSlider({required this.frame, required this.onChanged});

  final CropFrame frame;
  final ValueChanged<CropFrame> onChanged;

  static final double _log = math.log(CropFrame.maxZoom);

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final t = (math.log(frame.zoom) / _log).clamp(0.0, 1.0);
    return SizedBox(
      height: 20,
      child: SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 2,
          activeTrackColor: c.bd,
          inactiveTrackColor: c.bd,
          thumbColor: c.paper,
          trackShape: const RectangularSliderTrackShape(),
          overlayShape: SliderComponentShape.noOverlay,
          thumbShape: _SquareThumb(border: c.fg1),
          showValueIndicator: ShowValueIndicator.never,
        ),
        child: Slider(
          key: ForgeKeys.cropZoomSlider,
          value: t,
          onChanged: (v) =>
              onChanged(frame.zoomed(v < .005 ? 1 : math.exp(v * _log))),
        ),
      ),
    );
  }
}

/// Poignée carrée 16 : fond `thumbColor`, filet 2 [border].
class _SquareThumb extends SliderComponentShape {
  const _SquareThumb({required this.border});

  final Color border;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.square(16);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final rect = Rect.fromCenter(center: center, width: 16, height: 16);
    context.canvas
      ..drawRect(rect, Paint()..color = sliderTheme.thumbColor!)
      ..drawRect(
        rect.deflate(1),
        Paint()
          ..color = border
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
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
    // FT-099 : la place du cadre recto (196 + marges 24) dans la colonne de
    // 340 × 376.
    return Container(
      width: 244,
      height: 322,
      padding: const EdgeInsets.all(16),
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
            AppStrings.of(context).cropBackDrop(cardName),
            textAlign: TextAlign.center,
            style: ForgeText.ui(13, color: c.fg1, weight: FontWeight.w700),
          ),
          ForgeSecondaryButton(
            key: ForgeKeys.cropBackPick,
            label: AppStrings.of(context).cropPickFile,
            icon: ForgeIcons.folder,
            onPressed: onPick,
          ),
          Text(
            AppStrings.of(context).cropBackNote(code),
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
      // FT-099 (M3) : le dialogue fait lui-même 700 × 500.
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          shape: const RoundedRectangleBorder(),
          child: DesignsDialog(thumbnailImage: thumbnails),
        ),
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
                      AppStrings.of(context).designsTitle,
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
                        AppStrings.of(context).designsEmptyTitle,
                        style: ForgeText.ui(
                          14,
                          color: c.fg1,
                          weight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        AppStrings.of(context).designsEmptyText,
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
                        AppStrings.of(context).designsCardsGroup,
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
        return _DesktopDesigns(
          designs: designs,
          preview: preview,
          thumbnailImage: thumbnailImage,
        );
      },
    );
  }
}

/// FT-099 (M3) : Mes designs sur desktop, 700 × 500 : « Images de cartes »,
/// une ligne par design (triée par carte puis par nom), pied « Les images
/// importées restent ici pour tous vos decks. » + « Fermer ».
class _DesktopDesigns extends StatelessWidget {
  const _DesktopDesigns({
    required this.designs,
    required this.preview,
    required this.thumbnailImage,
  });

  final List<Design> designs;
  final PreviewState? preview;
  final ThumbnailImage thumbnailImage;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    final sorted = [...designs]
      ..sort((a, b) {
        final byCard = a.cardName.compareTo(b.cardName);
        return byCard != 0 ? byCard : a.name.compareTo(b.name);
      });
    return Container(
      width: 700,
      height: 500,
      decoration: BoxDecoration(
        color: c.sf,
        border: Border.all(color: c.fg1),
        boxShadow: ForgeShadow.ofColors(ForgeColors.of(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 54,
            padding: const EdgeInsets.only(left: 24, right: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.bd)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    AppStrings.of(context).designsTitle,
                    style: ForgeText.ui(
                      ForgeSize.title,
                      color: c.fg1,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
                _IconAction(
                  icon: ForgeIcons.x,
                  tooltip: AppStrings.of(context).designsCloseLabel,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          Expanded(
            child: sorted.isEmpty
                // Règle 1 : l'état vide actuel.
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 10,
                        children: [
                          Icon(ForgeIcons.images, size: 28, color: c.fg3),
                          Text(
                            AppStrings.of(context).designsEmptyTitle,
                            style: ForgeText.ui(
                              ForgeSize.body,
                              color: c.fg1,
                              weight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            AppStrings.of(context).designsEmptyText,
                            textAlign: TextAlign.center,
                            style: ForgeText.ui(ForgeSize.body, color: c.fg3),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                    children: [
                      Text(
                        AppStrings.of(context).designsCardsGroup,
                        style: ForgeText.ui(
                          ForgeSize.body,
                          color: c.fg1,
                          weight: FontWeight.w700,
                        ),
                      ),
                      for (final d in sorted)
                        _DesignLine(
                          design: d,
                          usage: preview?.designUsage(d) ?? 0,
                          thumbnailImage: thumbnailImage,
                        ),
                    ],
                  ),
          ),
          Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.bd)),
            ),
            child: Row(
              spacing: 10,
              children: [
                Expanded(
                  child: Text(
                    AppStrings.of(context).designsFooterNote,
                    style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
                  ),
                ),
                ForgeSecondaryButton.screen(
                  key: ForgeKeys.designsClose,
                  label: AppStrings.of(context).designsCloseLabel,
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Une ligne de Mes designs desktop (M3) : vignette 44 × 61, nom et
/// « Carte · taille », usage, Renommer · Remplacer · Supprimer.
class _DesignLine extends StatelessWidget {
  const _DesignLine({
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
    final id = design.id;
    return Container(
      height: 76,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.bd)),
      ),
      child: Row(
        spacing: 14,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(ForgeRadius.card),
            child: SizedBox(
              width: 44,
              height: 61,
              child: Image(
                image: thumbnailImage(Uri.file(design.frontPath)),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => ColoredBox(color: c.sf2),
              ),
            ),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  design.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.ui(
                    ForgeSize.body,
                    color: c.fg1,
                    weight: FontWeight.w700,
                  ),
                ),
                Text(
                  designRowCaption(design),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ForgeText.mono(ForgeSize.caption, color: c.fg3),
                ),
              ],
            ),
          ),
          if (usage > 0)
            ForgeChip(
              AppStrings.of(context).designUsageLabel(usage),
              tone: ForgeChipTone.inv,
            )
          else
            Text(
              AppStrings.of(context).designUsageLabel(0),
              style: ForgeText.ui(ForgeSize.caption, color: c.fg3),
            ),
          Row(
            spacing: 2,
            children: [
              _IconAction(
                key: ForgeKeys.designRename(id),
                icon: ForgeIcons.pencil,
                tooltip: AppStrings.of(context).designRenameLabel,
                onPressed: () => renameDesignDialog(context, cubit, design),
              ),
              _IconAction(
                key: ForgeKeys.designReplace(id),
                icon: ForgeIcons.upload,
                tooltip: AppStrings.of(context).designReplaceLabel,
                onPressed: () => replaceDesignImage(context, cubit, design),
              ),
              _IconAction(
                key: ForgeKeys.designDelete(id),
                icon: ForgeIcons.trash,
                tooltip: AppStrings.of(context).designDeleteLabel,
                onPressed: () =>
                    deleteDesignDialog(context, cubit, design, usage: usage),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Bouton icône 32 × 32 carré, icône `fg1` 16, infobulle.
class _IconAction extends StatelessWidget {
  const _IconAction({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = ForgeColors.of(context);
    return SizedBox.square(
      dimension: 32,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(shape: const RoundedRectangleBorder()),
        icon: Icon(icon, size: 16, color: c.fg1),
        onPressed: onPressed,
      ),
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
            AppStrings.of(context).designUsageLabel(usage),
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
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'rename',
                child: Text(AppStrings.of(context).designRenameLabel),
              ),
              PopupMenuItem(
                value: 'replace',
                child: Text(AppStrings.of(context).designReplaceLabel),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Text(AppStrings.of(context).designDeleteLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _rename(BuildContext context, ForgeCubit cubit) =>
      renameDesignDialog(context, cubit, design);

  Future<void> _replace(BuildContext context, ForgeCubit cubit) =>
      replaceDesignImage(context, cubit, design);

  Future<void> _delete(BuildContext context, ForgeCubit cubit) =>
      deleteDesignDialog(context, cubit, design, usage: usage);
}

/// « Renommer » (FT-077) : dialogue de nom, erreur de nom en place.
Future<void> renameDesignDialog(
  BuildContext context,
  ForgeCubit cubit,
  Design design,
) async {
  final controller = TextEditingController(text: design.name);
  await showDialog<void>(
    context: context,
    builder: (dialog) {
      DesignNameError? error;
      return StatefulBuilder(
        builder: (dialog, setState) => AlertDialog(
          title: Text(AppStrings.of(context).designRenameLabel),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              errorText: error == null
                  ? null
                  : AppStrings.of(context).designNameErrorLabel(error!),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: Text(AppStrings.of(context).cropCancelLabel),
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
              child: Text(AppStrings.of(context).designRenameLabel),
            ),
          ],
        ),
      );
    },
  );
  controller.dispose();
}

/// « Remplacer l'image… » (FT-077) : ferme Mes designs, puis le sélecteur.
Future<void> replaceDesignImage(
  BuildContext context,
  ForgeCubit cubit,
  Design design,
) async {
  Navigator.of(context).pop();
  await cubit.pickReplacementImage(design);
}

/// « Supprimer » (FT-077) : confirmation, puis la suppression.
Future<void> deleteDesignDialog(
  BuildContext context,
  ForgeCubit cubit,
  Design design, {
  required int usage,
}) async {
  final code =
      cubit.state.preview?.cards
          .where((c) => c.design?.id == design.id)
          .firstOrNull
          ?.code ??
      '';
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(AppStrings.of(context).deleteDesignTitle(design.name)),
      content: Text(
        AppStrings.of(context).deleteDesignBody(
          design,
          usage: usage,
          code: code,
          copy: GameScope.copyOf(context),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: Text(AppStrings.of(context).cropCancelLabel),
        ),
        ForgeDestructiveButton(
          label: AppStrings.of(context).designDeleteLabel,
          onPressed: () => Navigator.of(dialog).pop(true),
        ),
      ],
    ),
  );
  if (confirmed ?? false) await cubit.deleteDesign(design);
}
