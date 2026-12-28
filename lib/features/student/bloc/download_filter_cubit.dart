import 'package:flutter_bloc/flutter_bloc.dart';

class DownloadFilterCubit extends Cubit<String> {
  DownloadFilterCubit() : super('All');
  void select(String value) => emit(value);
}
