import 'package:objectbox/objectbox.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'db/objectbox.g.dart';
class ObjectBox {
  late final Store store;
  
  ObjectBox._create(this.store) {
    // Add any additional setup code, e.g. build queries.
  }

  static Future<ObjectBox> create() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final store = await openStore(directory: p.join(docsDir.path));
    return ObjectBox._create(store);
  }
}

@Entity()
class SensorData {
  @Id()
  int id = 0;

  @Property(type: PropertyType.short)
  int angle = 0;
  @Property(type: PropertyType.float)
  double windSpeed = 0;
  @Property(type: PropertyType.short)
  int pressure = 0;
  @Property(type: PropertyType.float)
  double temperature = 0;
  @Property(type: PropertyType.short)
  int humidity = 0;
  @Property(type: PropertyType.float)
  double battery = 0;

  @Property(type: PropertyType.date)
  DateTime? timestamp;
}