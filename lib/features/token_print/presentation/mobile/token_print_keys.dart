import 'package:flutter/widgets.dart';

/// Clés de test de l'Accueil et de l'impression thermique de jetons.
abstract final class TokenPrintKeys {
  // --- Accueil (FT-070) ---
  static const deckEntry = Key('tokenPrint.home.deck');
  static const tokensEntry = Key('tokenPrint.home.tokens');
  static const printerStatus = Key('tokenPrint.home.printerStatus');

  // --- Jetons thermiques (FT-071) ---
  static const tokensScreen = Key('tokenPrint.screen');
  static const searchField = Key('tokenPrint.search.field');
  static const searchBox = Key('tokenPrint.search.box');
  static const searchClear = Key('tokenPrint.search.clear');
  static const searchRetry = Key('tokenPrint.search.retry');
  static const skeletons = Key('tokenPrint.search.skeletons');
  static const printerBand = Key('tokenPrint.printerBand');
  static const printSeries = Key('tokenPrint.printSeries');
  static const paperLine = Key('tokenPrint.paperLine');
  static const seriesCount = Key('tokenPrint.seriesCount');
  static Key resultTile(int i) => Key('tokenPrint.result.$i');
  static Key resultArt(int i) => Key('tokenPrint.result.$i.art');

  static const previewSheet = Key('tokenPrint.preview');
  static const previewScrim = Key('tokenPrint.preview.scrim');
  static const previewClose = Key('tokenPrint.preview.close');
  static const previewTicket = Key('tokenPrint.preview.ticket');
  static const previewMinus = Key('tokenPrint.preview.minus');
  static const previewPlus = Key('tokenPrint.preview.plus');
  static const previewAdd = Key('tokenPrint.preview.add');
  static const previewPrintNow = Key('tokenPrint.preview.printNow');
  static const previewRetry = Key('tokenPrint.preview.retry');

  static const stripButton = Key('tokenPrint.series.strip');
  static Key seriesRow(int i) => Key('tokenPrint.series.$i');
  static Key seriesTicket(int i) => Key('tokenPrint.series.$i.ticket');
  static Key seriesMinus(int i) => Key('tokenPrint.series.$i.minus');
  static Key seriesPlus(int i) => Key('tokenPrint.series.$i.plus');
  static Key seriesRemove(int i) => Key('tokenPrint.series.$i.remove');
  static Key seriesSwipe(int i) => Key('tokenPrint.series.$i.swipe');

  static const stripBack = Key('tokenPrint.strip.back');
  static const stripImage = Key('tokenPrint.strip.image');

  // --- Imprimante, impression, réglages (FT-072) ---
  static const pickerSheet = Key('tokenPrint.picker');
  static const pickerScrim = Key('tokenPrint.picker.scrim');
  static const pickerClose = Key('tokenPrint.picker.close');
  static const pickerAction = Key('tokenPrint.picker.action');
  static const otherDevices = Key('tokenPrint.picker.others');
  static Key deviceRow(String id) => Key('tokenPrint.picker.device.$id');

  static const printScreen = Key('tokenPrint.print');
  static const printCounter = Key('tokenPrint.print.counter');
  static const printCancel = Key('tokenPrint.print.cancel');
  static const printRetry = Key('tokenPrint.print.retry');
  static const printBack = Key('tokenPrint.print.back');
  static const printAgain = Key('tokenPrint.print.again');
  static const printNewSeries = Key('tokenPrint.print.newSeries');

  static const settingsBack = Key('tokenPrint.settings.back');
  static const forgetPrinter = Key('tokenPrint.settings.forget');
  static const choosePrinterRow = Key('tokenPrint.settings.choose');
  static Key densityOption(int i) => Key('tokenPrint.settings.density.$i');
}
