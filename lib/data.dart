import 'package:flutter/material.dart';
import 'theme.dart';
import 'app_state.dart' show appState;

/// Demo ma'lumotlar. Keyin API'ga ulanadi: GET /doctors, jonli navbat va h.k.
class Doctor {
  Doctor({
    required this.id,
    required this.name,
    required this.initials,
    required this.spec,
    required this.rating,
    required this.years,
    required this.patients,
    required this.price,
    required this.color,
    required this.plus,
    this.current = 0,
    this.waiting = 0,
    this.startsAt,
    this.apiData,
  });

  final String id, name, initials, spec;
  final double rating;
  final int years, patients, price;
  final Color color;
  final bool plus;
  final String? startsAt; // null bo'lsa — hozir qabulda
  final Map<String, dynamic>? apiData;
  int current, waiting;

  bool get live => apiData == null && startsAt == null;
  String get shortName => name.replaceFirst('Dr. ', 'Dr. ').split(' ').take(3).join(' ');
}

final doctors = <Doctor>[
  Doctor(id: 'ak', name: 'Dr. Aziza Karimova', initials: 'AK', spec: 'Kardiolog', rating: 4.9, years: 12, patients: 1200, price: 150000, color: kYellow, plus: true, current: 11, waiting: 6),
  Doctor(id: 'da', name: 'Dr. Dilshod Aliyev', initials: 'DA', spec: 'Nevrolog', rating: 4.8, years: 9, patients: 860, price: 140000, color: const Color(0xFFE8DCB0), plus: true, current: 4, waiting: 2),
  Doctor(id: 'ms', name: 'Dr. Malika Saidova', initials: 'MS', spec: 'Pediatr', rating: 5.0, years: 15, patients: 2100, price: 160000, color: const Color(0xFFFFD94D), plus: true, startsAt: '14:00'),
  Doctor(id: 'bt', name: 'Dr. Bobur Toshev', initials: 'BT', spec: 'Terapevt', rating: 4.7, years: 7, patients: 640, price: 120000, color: const Color(0xFFE6E2D6), plus: false, current: 8, waiting: 3),
  Doctor(id: 'nr', name: 'Dr. Nodira Rasulova', initials: 'NR', spec: 'Stomatolog', rating: 4.9, years: 11, patients: 1500, price: 180000, color: const Color(0xFFF7E3A1), plus: false, current: 2, waiting: 4),
];

const specialties = ['Terapevt', 'Kardiolog', 'Pediatr', 'Nevrolog', 'Stomatolog'];

/// Bee's Plus narxi (bir kishi, oyiga). Adminkada o'zgartiriladi — ilova serverdan oladi.
int get plusPrice => appState.plusPrice;

// ─── Klinikalar (API: Clinic) ───────────────────────

class Clinic {
  const Clinic({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.hours,
    required this.distanceKm,
    required this.rating,
    required this.plus,
    required this.services,
    required this.doctorIds,
    required this.open,
  });
  final String id, name, address, phone, hours;
  final double distanceKm, rating;
  final bool plus, open; // plus = insuranceEnabled
  final List<String> services, doctorIds;
}

const clinics = <Clinic>[
  Clinic(id: 'c1', name: 'Bees Clinic Chilonzor', address: 'Chilonzor 9-kvartal, 14-uy', phone: '+998 71 200 10 10', hours: '08:00 – 20:00', distanceKm: 1.2, rating: 4.9, plus: true, open: true, services: ['Kardiologiya', 'Pediatriya', 'UZI', 'Laboratoriya'], doctorIds: ['ak', 'ms']),
  Clinic(id: 'c2', name: 'Bees Clinic Yunusobod', address: 'Yunusobod 4-mavze, Amir Temur 108', phone: '+998 71 200 20 20', hours: '08:00 – 18:00', distanceKm: 4.8, rating: 4.8, plus: true, open: true, services: ['Nevrologiya', 'Terapiya', 'MRT', 'Laboratoriya'], doctorIds: ['da', 'bt']),
  Clinic(id: 'c3', name: 'Dental Bees', address: 'Mirobod, Oybek ko‘chasi 22', phone: '+998 71 200 30 30', hours: '09:00 – 19:00', distanceKm: 6.3, rating: 4.9, plus: false, open: false, services: ['Stomatologiya', 'Rentgen'], doctorIds: ['nr']),
];

// ─── Tahlillar (API: clinic_medical_documents) ──────

class LabRow {
  const LabRow(this.name, this.value, this.unit, this.range, {this.flag = 0});
  final String name, value, unit, range;
  final int flag; // -1 past, 0 me'yor, 1 yuqori
}

class LabResult {
  const LabResult({required this.id, required this.title, required this.clinic, required this.date, required this.ready, this.rows = const [], this.fileName = ''});
  final String id, title, clinic, date, fileName;
  final bool ready;
  final List<LabRow> rows;
  int get abnormal => rows.where((r) => r.flag != 0).length;
}

const labs = <LabResult>[
  LabResult(id: 'l1', title: 'Umumiy qon tahlili', clinic: 'Bees Clinic Chilonzor', date: 'Bugun, 09:40', ready: false),
  LabResult(id: 'l2', title: 'Biokimyoviy tahlil', clinic: 'Bees Clinic Chilonzor', date: '3 dekabr', ready: true, fileName: 'biokimyo_0312.pdf', rows: [
    LabRow('Glyukoza', '5.4', 'mmol/l', '3.9 – 6.1'),
    LabRow('Xolesterin', '6.2', 'mmol/l', '< 5.2', flag: 1),
    LabRow('ALT', '28', 'U/l', '< 41'),
    LabRow('AST', '24', 'U/l', '< 40'),
    LabRow('Kreatinin', '84', 'µmol/l', '62 – 106'),
  ]),
  LabResult(id: 'l3', title: 'Umumiy qon tahlili', clinic: 'Bees Clinic Yunusobod', date: '28 noyabr', ready: true, fileName: 'qon_2811.pdf', rows: [
    LabRow('Gemoglobin', '138', 'g/l', '130 – 170'),
    LabRow('Eritrotsitlar', '4.7', '×10¹²/l', '4.3 – 5.7'),
    LabRow('Leykotsitlar', '6.1', '×10⁹/l', '4.0 – 9.0'),
    LabRow('Trombotsitlar', '245', '×10⁹/l', '180 – 320'),
    LabRow('ECHT', '8', 'mm/soat', '2 – 15'),
  ]),
  LabResult(id: 'l4', title: 'Vitamin D', clinic: 'Bees Clinic Chilonzor', date: '12 oktabr', ready: true, fileName: 'vitd_1210.pdf', rows: [
    LabRow('25(OH) D', '18', 'ng/ml', '30 – 100', flag: -1),
  ]),
];

// ─── Retseptlar (API: prescriptions) ────────────────

class Medication {
  const Medication(this.name, this.dose, this.schedule, this.days);
  final String name, dose, schedule;
  final int days;
}

class Prescription {
  const Prescription({required this.code, required this.doctorId, required this.clinic, required this.date, required this.diagnosis, required this.meds, required this.instructions, required this.active});
  final String code, doctorId, clinic, date, diagnosis, instructions;
  final List<Medication> meds;
  final bool active;
}

const prescriptions = <Prescription>[
  Prescription(
    code: 'RX-4821',
    doctorId: 'ak',
    clinic: 'Bees Clinic Chilonzor',
    date: '3 dekabr',
    diagnosis: 'Giperxolesterinemiya',
    meds: [Medication('Atorvastatin', '10 mg', 'Kechqurun 1 ta', 30), Medication('Omega-3', '1000 mg', 'Ovqatdan keyin, kuniga 1 ta', 60)],
    instructions: 'Yog‘li ovqatni kamaytiring, kuniga 30 daqiqa piyoda yuring. 1 oydan keyin qayta tahlil.',
    active: true,
  ),
  Prescription(
    code: 'RX-4710',
    doctorId: 'bt',
    clinic: 'Bees Clinic Yunusobod',
    date: '12 oktabr',
    diagnosis: 'D vitamini yetishmovchiligi',
    meds: [Medication('Vitamin D3', '2000 XB', 'Ertalab 1 ta', 60)],
    instructions: 'Ovqat bilan birga iching.',
    active: true,
  ),
  Prescription(
    code: 'RX-4402',
    doctorId: 'da',
    clinic: 'Bees Clinic Yunusobod',
    date: '28 avgust',
    diagnosis: 'Kuchlanish tipidagi bosh og‘rig‘i',
    meds: [Medication('Ibuprofen', '400 mg', 'Og‘riqda, kuniga 2 tagacha', 5)],
    instructions: 'Ko‘p suyuqlik iching, uyquni tartibga soling.',
    active: false,
  ),
];

Doctor doctorById(String id) => doctors.firstWhere((d) => d.id == id);

class Member {
  Member(this.initials, this.name, this.sub, this.color, {this.selected = true});
  final String initials, name, sub;
  final Color color;
  bool selected;
}
