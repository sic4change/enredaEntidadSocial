import 'package:enreda_empresas/app/home/participants/participant_detail/curriculum/multi_select_activities_button.dart';
import 'package:enreda_empresas/app/models/activity.dart';
import 'package:enreda_empresas/app/models/choice.dart';
import 'package:enreda_empresas/app/services/database.dart';
import 'package:enreda_empresas/app/services/location_cache.dart';
import 'package:enreda_empresas/app/values/strings.dart';
import 'package:enreda_empresas/app/values/values.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Diálogo para elegir las tareas de la actividad [selectedProfession].
///
/// Las tareas se toman del catálogo ya cargado en [LocationCache]; solo las
/// que no estén en él se piden a Firestore. Se muestran en el orden de
/// [activitiesIds], y las que no se encuentren se omiten en lugar de dejar el
/// diálogo vacío.
Widget streamBuilderDropdownProfessionActivities(
  BuildContext context,
  Choice? selectedProfession,
  List<String> activitiesIds,
  Set<Activity> selectedActivities,
  Function(String text) onTextChanged,
  String initialOtherText,
) {
  final ids = activitiesIds.toSet().toList();
  if (selectedProfession == null || ids.isEmpty) {
    return _emptyDialog(context);
  }

  final database = Provider.of<Database>(context, listen: false);
  return FutureBuilder<List<Activity>>(
    future: _resolveActivities(database, ids),
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      final activities = snapshot.data ?? const <Activity>[];
      if (activities.isEmpty) return _emptyDialog(context);

      final items = activities
          .map((activity) => MultiSelectDialogItem<Activity>(
                activity,
                activity.name,
                selectedProfession.name,
              ))
          .toList();
      return MultiSelectActivitiesDialog<Activity>(
        itemsSet: {items},
        initialSelectedValuesSet: selectedActivities,
        onTextChanged: (text) => onTextChanged(text),
        initialOtherText: initialOtherText,
      );
    },
  );
}

Future<List<Activity>> _resolveActivities(
    Database database, List<String> ids) async {
  final byId = <String, Activity>{
    for (final a in LocationCache.instance.activities)
      if (a.id != null) a.id!: a,
  };
  final missing = ids.where((id) => !byId.containsKey(id)).toList();
  await Future.wait(missing.map((id) async {
    try {
      final activity = await database
          .activityStreamProfessionId(id)
          .first
          .timeout(const Duration(seconds: 10));
      byId[id] = activity;
    } catch (_) {
      // Tarea inexistente o sin conexión: se omite.
    }
  }));
  return [
    for (final id in ids)
      if (byId[id] != null) byId[id]!,
  ];
}

Widget _emptyDialog(BuildContext context) {
  return AlertDialog(
    content: const Text(StringConst.FORM_ACTIVITIES_EMPTY),
    actions: <Widget>[
      ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary900),
        onPressed: () => Navigator.pop(context),
        child: const Text(
          StringConst.FORM_ACCEPT,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    ],
  );
}
