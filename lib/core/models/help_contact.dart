class HelpContact {
  const HelpContact({
    required this.id,
    required this.patientId,
    required this.displayName,
    required this.phone,
    this.relationship,
    this.isPrimary = false,
  });

  final String id;
  final String patientId;
  final String displayName;
  final String phone;
  final String? relationship;
  final bool isPrimary;

  factory HelpContact.fromJson(Map<String, dynamic> json) {
    return HelpContact(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      displayName: json['display_name'] as String,
      phone: json['phone'] as String,
      relationship: json['relationship'] as String?,
      isPrimary: json['is_primary'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toInsertJson() {
    return {
      'patient_id': patientId,
      'display_name': displayName,
      'phone': phone,
      'relationship': relationship,
      'is_primary': isPrimary,
    };
  }

  Map<String, dynamic> toLocalJson() {
    return {
      'id': id,
      ...toInsertJson(),
    };
  }
}

HelpContact? primaryHelpContact(List<HelpContact> contacts) {
  if (contacts.isEmpty) return null;
  for (final contact in contacts) {
    if (contact.isPrimary) return contact;
  }
  return contacts.first;
}
