/// Canonical geometry candidate descriptions are determined by the actual
/// option text, never the correct-answer index or the task's target token.
enum GeometryCandidate {
  parallel, perpendicular, oblique, rightAngle, acuteAngle, obtuseAngle,
  square, rectangle, equilateralTriangle, isoscelesTriangle,
  radius, diameter, center;

  static GeometryCandidate? fromChoice(String family,String label) => switch((family,label)) {
    ('lines','parallel')=>parallel,
    ('lines','senkrecht')=>perpendicular,
    ('lines','weder noch')=>oblique,
    ('angle','rechter Winkel')=>rightAngle,
    ('angle','spitzer Winkel')=>acuteAngle,
    ('angle','stumpfer Winkel')=>obtuseAngle,
    ('figure','Quadrat')=>square,
    ('figure','Rechteck')=>rectangle,
    ('figure','gleichseitiges Dreieck')=>equilateralTriangle,
    ('figure','gleichschenkliges Dreieck')=>isoscelesTriangle,
    ('circle','Radius')=>radius,
    ('circle','Durchmesser')=>diameter,
    ('circle','Mittelpunkt')=>center,
    _=>null,
  };

  static String? familyFromKey(String key) {
    final parts=key.split(':');final i=parts.indexOf('geomrel');
    if(i<0||parts.length<=i+1)return null;
    final family=parts[i+1];
    return ['lines','angle','figure','circle'].contains(family)?family:null;
  }

  String get description=>switch(this){
    parallel=>'Zwei getrennte waagerechte Geraden mit gleichbleibendem Abstand',
    perpendicular=>'Eine waagerechte und eine vertikal verlaufende Gerade kreuzen sich im Quadrat-Eckmaß',
    oblique=>'Zwei schräg zueinander verlaufende Geraden schneiden sich ohne Quadrat-Eckmaß',
    rightAngle=>'Zwei Schenkel mit Öffnung wie eine Quadratecke',
    acuteAngle=>'Zwei Schenkel mit Öffnung kleiner als eine Quadratecke',
    obtuseAngle=>'Zwei Schenkel mit Öffnung größer als eine Quadratecke',
    square=>'Vier gleich lange Seiten und vier Winkel wie Quadratecken',
    rectangle=>'Vier Winkel wie Quadratecken; zwei längere und zwei kürzere Seiten',
    equilateralTriangle=>'Drei Seiten mit demselben Längenstrich',
    isoscelesTriangle=>'Zwei gleich lange Seiten mit demselben Längenstrich und eine verschieden lange Grundseite',
    radius=>'Kreis mit markierter Strecke vom Mittelpunkt zu einem Randpunkt',
    diameter=>'Kreis mit markierter Strecke von Rand zu Rand durch die Mitte',
    center=>'Kreis mit einem markierten Punkt in der Mitte, ohne Strecke',
  };

  /// Only the two exact legacy prompts were ambiguous. Preserve stored keys,
  /// ordering and scoring, and clarify the exclusive candidate comparison.
  static String clarifyPrompt(String key,String prompt) {
    if(!key.contains('geomrel:figure:'))return prompt;
    if(prompt=='Welche Figur hat mindestens zwei gleich lange Seiten und ist ein Dreieck?')
      return 'Welche abgebildete Figur ist ein Dreieck mit genau zwei gleich langen Seiten?';
    if(prompt=='Welche Figur hat vier rechte Winkel, aber nicht zwingend vier gleich lange Seiten?')
      return 'Welche abgebildete Figur hat vier rechte Winkel und zwei unterschiedlich lange Seitenpaare?';
    return prompt;
  }
}
