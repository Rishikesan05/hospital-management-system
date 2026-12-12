import 'dart:typed_data';

class UserSession {
  final int id;
  final String username;
  final String fullName;
  final String role;
  final String? department;
  final String? token;
  final Map<String, bool> permissions;

  const UserSession({
    required this.id,
    required this.username,
    required this.fullName,
    required this.role,
    this.department,
    this.token,
    required this.permissions,
  });

  bool canAccess(String moduleKey) {
    if (role == 'Administrator') return true;
    return permissions[moduleKey] == true;
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

class Patient {
  final int id;
  final String code;
  final String fullName;
  final String nic;
  final int ageYears;
  final String gender;
  final String bloodGroup;
  final String phone;
  final String status;
  final String address;
  final String? allergies;

  const Patient({
    required this.id,
    required this.code,
    required this.fullName,
    required this.nic,
    required this.ageYears,
    required this.gender,
    required this.bloodGroup,
    required this.phone,
    required this.status,
    required this.address,
    this.allergies,
  });

  Patient copyWith({
    String? fullName,
    String? nic,
    int? ageYears,
    String? gender,
    String? bloodGroup,
    String? phone,
    String? status,
    String? address,
    String? allergies,
  }) {
    return Patient(
      id: id,
      code: code,
      fullName: fullName ?? this.fullName,
      nic: nic ?? this.nic,
      ageYears: ageYears ?? this.ageYears,
      gender: gender ?? this.gender,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      phone: phone ?? this.phone,
      status: status ?? this.status,
      address: address ?? this.address,
      allergies: allergies ?? this.allergies,
    );
  }
}

class PatientDocument {
  final int id;
  final String patientCode;
  final String fileName;
  final String dateLabel;
  final String category;
  final Uint8List? bytes;
  final String mimeType;
  final String? sizeLabel;

  const PatientDocument({
    required this.id,
    required this.patientCode,
    required this.fileName,
    required this.dateLabel,
    required this.category,
    this.bytes,
    this.mimeType = 'application/pdf',
    this.sizeLabel,
  });
}

class AdmissionRecord {
  final int id;
  final String code;
  final String patientCode;
  final String patientName;
  final String wardBed;
  final String admitDate;
  final String doctorName;
  final String status;

  const AdmissionRecord({
    required this.id,
    required this.code,
    required this.patientCode,
    required this.patientName,
    required this.wardBed,
    required this.admitDate,
    required this.doctorName,
    required this.status,
  });

  AdmissionRecord copyWith({String? status}) => AdmissionRecord(
        id: id,
        code: code,
        patientCode: patientCode,
        patientName: patientName,
        wardBed: wardBed,
        admitDate: admitDate,
        doctorName: doctorName,
        status: status ?? this.status,
      );
}

class DoctorShift {
  final String day;
  final String hours;
  final int slots;
  final bool isToday;

  const DoctorShift({
    required this.day,
    required this.hours,
    required this.slots,
    this.isToday = false,
  });
}

class Doctor {
  final int id;
  final String code;
  final String fullName;
  final String slmcNo;
  final String department;
  final String specialization;
  final String room;
  final double feeLkr;
  final String status;
  final List<DoctorShift> schedule;

  const Doctor({
    required this.id,
    required this.code,
    required this.fullName,
    required this.slmcNo,
    required this.department,
    required this.specialization,
    required this.room,
    required this.feeLkr,
    required this.status,
    required this.schedule,
  });

  Doctor copyWith({
    String? fullName,
    String? slmcNo,
    String? department,
    String? specialization,
    String? room,
    double? feeLkr,
    String? status,
    List<DoctorShift>? schedule,
  }) {
    return Doctor(
      id: id,
      code: code,
      fullName: fullName ?? this.fullName,
      slmcNo: slmcNo ?? this.slmcNo,
      department: department ?? this.department,
      specialization: specialization ?? this.specialization,
      room: room ?? this.room,
      feeLkr: feeLkr ?? this.feeLkr,
      status: status ?? this.status,
      schedule: schedule ?? this.schedule,
    );
  }
}

class Appointment {
  final int id;
  final String code;
  final String token;
  final String patientCode;
  final String patientName;
  final String doctorName;
  final String department;
  final String dateLabel;
  final String timeSlot;
  final String visitType;
  final String status;

  const Appointment({
    required this.id,
    required this.code,
    required this.token,
    required this.patientCode,
    required this.patientName,
    required this.doctorName,
    required this.department,
    required this.dateLabel,
    required this.timeSlot,
    required this.visitType,
    required this.status,
  });

  Appointment copyWith({String? dateLabel, String? timeSlot, String? status}) {
    return Appointment(
      id: id,
      code: code,
      token: token,
      patientCode: patientCode,
      patientName: patientName,
      doctorName: doctorName,
      department: department,
      dateLabel: dateLabel ?? this.dateLabel,
      timeSlot: timeSlot ?? this.timeSlot,
      visitType: visitType,
      status: status ?? this.status,
    );
  }
}

class EmrRecord {
  final int id;
  final String code;
  final String dateLabel;
  final String patientCode;
  final String patientName;
  final String doctorName;
  final String department;
  final String diagnosis;
  final String notes;
  final int medCount;
  final String status;

  const EmrRecord({
    required this.id,
    required this.code,
    required this.dateLabel,
    required this.patientCode,
    required this.patientName,
    required this.doctorName,
    required this.department,
    required this.diagnosis,
    required this.notes,
    required this.medCount,
    required this.status,
  });
}

class LabParameter {
  final String name;
  final String refRange;
  final String value;
  final bool isHigh;

  const LabParameter({
    required this.name,
    required this.refRange,
    required this.value,
    this.isHigh = false,
  });
}

class LabTest {
  final int id;
  final String code;
  final String dateTimeLabel;
  final String patientCode;
  final String patientName;
  final String testName;
  final String category;
  final double feeLkr;
  final String doctorName;
  final String invoiceNo;
  final String? sampleCode;
  final String status;
  final List<LabParameter> parameters;

  const LabTest({
    required this.id,
    required this.code,
    required this.dateTimeLabel,
    required this.patientCode,
    required this.patientName,
    required this.testName,
    required this.category,
    required this.feeLkr,
    required this.doctorName,
    required this.invoiceNo,
    this.sampleCode,
    required this.status,
    this.parameters = const [],
  });

  LabTest copyWith({
    String? sampleCode,
    String? status,
    List<LabParameter>? parameters,
  }) {
    return LabTest(
      id: id,
      code: code,
      dateTimeLabel: dateTimeLabel,
      patientCode: patientCode,
      patientName: patientName,
      testName: testName,
      category: category,
      feeLkr: feeLkr,
      doctorName: doctorName,
      invoiceNo: invoiceNo,
      sampleCode: sampleCode ?? this.sampleCode,
      status: status ?? this.status,
      parameters: parameters ?? this.parameters,
    );
  }
}

class MedicineItem {
  final int id;
  final String code;
  final String name;
  final String batchNo;
  final int stockQty;
  final int minStock;
  final String unit;
  final String expiryLabel;
  final bool isExpiringSoon;
  final double unitPriceLkr;

  const MedicineItem({
    required this.id,
    required this.code,
    required this.name,
    required this.batchNo,
    required this.stockQty,
    required this.minStock,
    required this.unit,
    required this.expiryLabel,
    required this.isExpiringSoon,
    required this.unitPriceLkr,
  });

  bool get isLowStock => stockQty < minStock;

  MedicineItem copyWith({int? stockQty, String? batchNo}) => MedicineItem(
        id: id,
        code: code,
        name: name,
        batchNo: batchNo ?? this.batchNo,
        stockQty: stockQty ?? this.stockQty,
        minStock: minStock,
        unit: unit,
        expiryLabel: expiryLabel,
        isExpiringSoon: isExpiringSoon,
        unitPriceLkr: unitPriceLkr,
      );
}

class PrescriptionOrder {
  final int id;
  final String code;
  final String patientCode;
  final String patientName;
  final String doctorName;
  final String invoiceNo;
  final double amountLkr;
  final int medCount;
  final String status;

  const PrescriptionOrder({
    required this.id,
    required this.code,
    required this.patientCode,
    required this.patientName,
    required this.doctorName,
    required this.invoiceNo,
    required this.amountLkr,
    required this.medCount,
    required this.status,
  });

  PrescriptionOrder copyWith({String? status}) => PrescriptionOrder(
        id: id,
        code: code,
        patientCode: patientCode,
        patientName: patientName,
        doctorName: doctorName,
        invoiceNo: invoiceNo,
        amountLkr: amountLkr,
        medCount: medCount,
        status: status ?? this.status,
      );
}

class ChargeLine {
  final String label;
  final double amountLkr;

  const ChargeLine({required this.label, required this.amountLkr});
}

class Invoice {
  final int id;
  final String invoiceNo;
  final String patientCode;
  final String patientName;
  final String servicesSummary;
  final List<ChargeLine> lines;
  final double totalLkr;
  final double paidLkr;
  final String status;
  final String? paymentMode;

  const Invoice({
    required this.id,
    required this.invoiceNo,
    required this.patientCode,
    required this.patientName,
    required this.servicesSummary,
    required this.lines,
    required this.totalLkr,
    required this.paidLkr,
    required this.status,
    this.paymentMode,
  });

  double get balanceDue => (totalLkr - paidLkr).clamp(0, double.infinity);

  Invoice copyWith({double? paidLkr, String? status, String? paymentMode}) => Invoice(
        id: id,
        invoiceNo: invoiceNo,
        patientCode: patientCode,
        patientName: patientName,
        servicesSummary: servicesSummary,
        lines: lines,
        totalLkr: totalLkr,
        paidLkr: paidLkr ?? this.paidLkr,
        status: status ?? this.status,
        paymentMode: paymentMode ?? this.paymentMode,
      );
}

class PaymentReceipt {
  final String receiptNo;
  final String patientName;
  final String method;
  final double amountLkr;

  const PaymentReceipt({
    required this.receiptNo,
    required this.patientName,
    required this.method,
    required this.amountLkr,
  });
}

class StaffMember {
  final int id;
  final String code;
  final String name;
  final String role;
  final String department;
  final String attendanceStatus;
  final String? clockIn;

  const StaffMember({
    required this.id,
    required this.code,
    required this.name,
    required this.role,
    required this.department,
    required this.attendanceStatus,
    this.clockIn,
  });

  StaffMember copyWith({
    String? name,
    String? role,
    String? department,
    String? attendanceStatus,
    String? clockIn,
  }) {
    return StaffMember(
      id: id,
      code: code,
      name: name ?? this.name,
      role: role ?? this.role,
      department: department ?? this.department,
      attendanceStatus: attendanceStatus ?? this.attendanceStatus,
      clockIn: clockIn ?? this.clockIn,
    );
  }
}

class LeaveRequest {
  final int id;
  final String staffName;
  final String roleUnit;
  final String leaveDetail;
  final String status;

  const LeaveRequest({
    required this.id,
    required this.staffName,
    required this.roleUnit,
    required this.leaveDetail,
    required this.status,
  });

  LeaveRequest copyWith({String? status}) => LeaveRequest(
        id: id,
        staffName: staffName,
        roleUnit: roleUnit,
        leaveDetail: leaveDetail,
        status: status ?? this.status,
      );
}

class AuditLogEntry {
  final String time;
  final String user;
  final String role;
  final String action;
  final String recordRef;

  const AuditLogEntry({
    required this.time,
    required this.user,
    required this.role,
    required this.action,
    required this.recordRef,
  });
}
