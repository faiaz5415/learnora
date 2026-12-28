import 'package:flutter_bloc/flutter_bloc.dart';
import '../../auth/model/auth_session.dart';

class AdminDirectoryState {
  const AdminDirectoryState({this.query = '', this.role, this.active});
  final String query;
  final AppRole? role;
  final bool? active;

  List<AuthUser> apply(List<AuthUser> users) {
    final term = query.trim().toLowerCase();
    return users
        .where(
          (user) =>
              '${user.name} ${user.email}'.toLowerCase().contains(term) &&
              (role == null || user.role == role) &&
              (active == null || user.isActive == active),
        )
        .toList();
  }
}

class AdminDirectoryCubit extends Cubit<AdminDirectoryState> {
  AdminDirectoryCubit() : super(const AdminDirectoryState());
  void search(String value) => emit(
    AdminDirectoryState(query: value, role: state.role, active: state.active),
  );
  void filterRole(AppRole? value) => emit(
    AdminDirectoryState(query: state.query, role: value, active: state.active),
  );
  void filterStatus(bool? value) => emit(
    AdminDirectoryState(query: state.query, role: state.role, active: value),
  );
}
