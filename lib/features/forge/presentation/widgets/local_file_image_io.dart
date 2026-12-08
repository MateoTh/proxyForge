import 'dart:io';

import 'package:flutter/painting.dart';

/// Desktop et mobile : l'image est lue sur le disque.
ImageProvider localFileImage(String path) => FileImage(File(path));
