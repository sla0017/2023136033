import 'package:hive/hive.dart';

// 일반 밥집 데이터 모델
class Meal extends HiveObject {
  final String id;
  final String name;
  final String category; // 한식, 중식, 일식, 양식, 분식, 학식
  final int price; // 대표 가격 (원)
  final double distance; // 도보 이동 시간 (분)
  final String mapUrl; // 카카오/네이버 지도 링크
  String? userNote; // 사용자 메모
  bool isFavorite; // 즐겨찾기 여부

  Meal({
    required this.id,
    required this.name,
    required this.category,
    required this.price,
    required this.distance,
    required this.mapUrl,
    this.userNote,
    this.isFavorite = false,
  });
}

class MealAdapter extends TypeAdapter<Meal> {
  @override
  final int typeId = 0;

  @override
  Meal read(BinaryReader reader) {
    return Meal(
      id: reader.readString(),
      name: reader.readString(),
      category: reader.readString(),
      price: reader.readInt(),
      distance: reader.readDouble(),
      mapUrl: reader.readString(),
      userNote: reader.read() as String?, // 👈 여기 수정됨
      isFavorite: reader.readBool(),
    );
  }

  @override
  void write(BinaryWriter writer, Meal obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.name);
    writer.writeString(obj.category);
    writer.writeInt(obj.price);
    writer.writeDouble(obj.distance);
    writer.writeString(obj.mapUrl);
    writer.write(obj.userNote); // 👈 여기 수정됨
    writer.writeBool(obj.isFavorite);
  }
}

// 서관 / 미래창의관 학식 전용 모델 (날짜별 저장)
class CafeteriaMenu {
  final String hall; // '서관' 또는 '미래창의관'
  final String date; // 'YYYY-MM-DD' (날짜 동기화 기준 키)
  final String dayOfWeek; // '월', '화', '수', '목', '금'
  final String corner; // 코너명 (예: 중식, 중식(한식) 등)
  final String menuName; // 대표 메뉴
  final int price; // 가격

  CafeteriaMenu({
    required this.hall,
    required this.date,
    required this.dayOfWeek,
    required this.corner,
    required this.menuName,
    required this.price,
  });
}
