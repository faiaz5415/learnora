import 'package:flutter_bloc/flutter_bloc.dart';
import '../../auth/model/auth_session.dart';
import '../model/role_destination.dart';

class RoleNavigationCubit extends Cubit<int> {
  RoleNavigationCubit(AppRole role)
    : destinations = RoleNavigationConfig.destinations(role),
      super(0);

  final List<RoleDestination> destinations;

  void select(int index) {
    if (index >= 0 && index < destinations.length && state != index) {
      emit(index);
    }
  }

  void open(RoleDestination destination) {
    final index = destinations.indexOf(destination);
    if (index >= 0) select(index);
  }
}
