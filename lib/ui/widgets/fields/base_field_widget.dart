import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../models/field.dart';

abstract class BaseFieldWidget extends ConsumerWidget {
  final Field field;
  final bool isReadOnly;

  const BaseFieldWidget({
    super.key, 
    required this.field, 
    this.isReadOnly = true,
  });
}
