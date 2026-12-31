import 'dart:ui' as ui;
import 'package:flutter_test/flutter_test.dart';
import 'package:rechenblitz/subjects/german/german_competency.dart';
import 'package:rechenblitz/subjects/german/german_task_catalog.dart';
import 'package:rechenblitz/subjects/german/widgets/german_workbook_picture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every original picture task maps to its own nonempty font-independent canvas', () async {
    final tasks = GermanTaskCatalog.tasks.where((task) =>
        task.competencyId == GermanCompetencyId.wordRecognition).toList();
    expect(tasks, hasLength(24));
    expect(GermanWorkbookPicturePainter.supportedIds, tasks.map((task)=>task.id).toSet());
    final fingerprints=<int>{};
    for(final id in [...tasks.map((task)=>task.id), 'unknown-workbook-picture']){
      final recorder=ui.PictureRecorder();
      final canvas=ui.Canvas(recorder);
      GermanWorkbookPicturePainter(id).paint(canvas,const ui.Size(120,90));
      final picture=recorder.endRecording();
      final image=picture.toImageSync(120,90);
      final raw=await image.toByteData(format:ui.ImageByteFormat.rawRgba);
      expect(raw,isNotNull,reason:id);
      final bytes=raw!.buffer.asUint8List();
      var covered=0;
      for(var i=3;i<bytes.length;i+=4){if(bytes[i]>0)covered++;}
      expect(covered,greaterThan(600),reason:id);
      expect(covered,lessThan(120*90),reason:id);
      expect(fingerprints.add(Object.hashAll(bytes)),isTrue,reason:id);
      image.dispose();picture.dispose();
    }
    expect(fingerprints,hasLength(25));
    expect(GermanWorkbookPicturePainter.supportedIds.contains('unknown-workbook-picture'),isFalse);
  });
}
