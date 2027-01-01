/// Presentation-only relabeling of authored coded steps. The persisted choice
/// strings, accepted answers and draft values remain the original codes.
class GermanCodedSequencePresentation {
  const GermanCodedSequencePresentation._();

  static const _plantId='g4-sequence-plant';
  static const _libraryId='g4-sequence-library';
  // This non-monotonic bijection prevents guessing the ascending numeric
  // sequence. It is fixed across round resume, assessment and read-aloud.
  static const _plantCodes=<String,String>{'1':'C','2':'A','3':'D','4':'B'};
  static bool appliesTo(String taskId) => taskId==_plantId || taskId==_libraryId;

  static List<String> rawRows(String taskId,String prompt) {
    final parts=prompt.split(' · ');
    if(!appliesTo(taskId) || parts.length!=4)return parts;
    return [parts[1],parts[0],parts[3],parts[2]];
  }

  static String displayCode(String taskId,String code) =>
      taskId==_plantId ? (_plantCodes[code]??code) : code;

  static List<String> displayRows(String taskId,String prompt) =>
      rawRows(taskId,prompt).map((row){
        final boundary=row.indexOf(' ');
        if(boundary<1)return row;
        return '${displayCode(taskId,row.substring(0,boundary))}${row.substring(boundary)}';
      }).toList(growable:false);

  static String displayChoice(String taskId,String rawChoice) {
    if(taskId!=_plantId)return rawChoice;
    final codes=rawChoice.split(' – ');
    if(codes.length!=4 || codes.toSet().length!=4 ||
        codes.any((code)=>!_plantCodes.containsKey(code)))return rawChoice;
    return codes.map((code)=>displayCode(taskId,code)).join(' – ');
  }

  static String speechPrompt(String taskId,String prompt) {
    if(!appliesTo(taskId))return prompt;
    // Read the same row order and same labels as the child sees. Never read
    // raw numeric codes or the correct order just because source is authored
    // in canonical sequence.
    return displayRows(taskId,prompt).map((row){
      final boundary=row.indexOf(' ');
      if(boundary<1)return row;
      return '${row.substring(0,boundary)}: ${row.substring(boundary+1)}';
    }).join('. ');
  }
}
