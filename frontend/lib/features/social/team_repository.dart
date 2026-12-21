import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

import '../account/account_models.dart';
import '../billing/team_license.dart';

class TeamMembership {
  const TeamMembership({required this.teamId, required this.role});

  final String teamId;
  final String role;
  bool get isOwner => role == 'owner';

  factory TeamMembership.fromMap(Map<String, dynamic> data) => TeamMembership(
        teamId: data['teamId'] as String? ?? '',
        role: data['role'] as String? ?? 'member',
      );
}

class Team {
  const Team({
    required this.id,
    required this.name,
    required this.state,
    required this.photoPath,
    required this.ownerUid,
    required this.status,
    this.license,
    this.wrestlerCount = 0,
  });

  final String id;
  final String name;
  final String state;
  final String photoPath;
  final String ownerUid;
  final String status;
  final TeamLicense? license;
  final int wrestlerCount;

  factory Team.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return Team(
      id: doc.id,
      name: data['name'] as String? ?? '',
      state: data['state'] as String? ?? '',
      photoPath: data['photoPath'] as String? ?? '',
      ownerUid: data['ownerUid'] as String? ?? '',
      status: data['status'] as String? ?? '',
      license: data['license'] is Map
          ? TeamLicense.fromMap(
              Map<String, dynamic>.from(data['license'] as Map))
          : null,
      wrestlerCount: (data['wrestlerCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class TeamMember {
  final String uid;
  final String displayName;
  final String role;
  const TeamMember(
      {required this.uid, required this.displayName, required this.role});
  factory TeamMember.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? {};
    return TeamMember(
        uid: doc.id,
        displayName: data['displayName'] as String? ?? 'Wrestler',
        role: data['role'] as String? ?? 'member');
  }
}

class TeamRepository {
  TeamRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    FirebaseStorage? storage,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _functions = functions ?? FirebaseFunctions.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  final FirebaseStorage _storage;

  String get _uid {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw const AccountException('Sign in first.');
    return uid;
  }

  Stream<TeamMembership?> watchMembership() => _firestore
      .collection('users')
      .doc(_uid)
      .collection('privateData')
      .doc('team')
      .snapshots()
      .map((doc) => doc.exists ? TeamMembership.fromMap(doc.data()!) : null);

  Stream<Team?> watchTeam(String teamId) => _firestore
      .collection('teams')
      .doc(teamId)
      .snapshots()
      .map((doc) => doc.exists ? Team.fromFirestore(doc) : null);

  Stream<List<String>> watchMemberIds(String teamId) => _firestore
      .collection('teams')
      .doc(teamId)
      .collection('members')
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => doc.id).toList());

  Stream<String?> watchAccessCode(String teamId) => _firestore
      .collection('teams')
      .doc(teamId)
      .collection('private')
      .doc('access')
      .snapshots()
      .map((doc) => doc.data()?['code'] as String?);

  Stream<List<TeamMember>> watchMembers(String teamId,
          {bool removed = false}) =>
      _firestore
          .collection('teams')
          .doc(teamId)
          .collection(removed ? 'removedMembers' : 'members')
          .snapshots()
          .map((snapshot) =>
              snapshot.docs.map(TeamMember.fromFirestore).toList()
                ..sort((a, b) => a.displayName
                    .toLowerCase()
                    .compareTo(b.displayName.toLowerCase())));

  Future<void> removeMember(String uid) =>
      _call('removeTeamMember', {'memberUid': uid});
  Future<void> allowRejoin(String uid) =>
      _call('allowTeamMemberRejoin', {'memberUid': uid});

  Future<String> photoUrl(String photoPath) =>
      _storage.ref(photoPath).getDownloadURL();

  Future<Uint8List?> photoBytes(String photoPath) =>
      _storage.ref(photoPath).getData(5 * 1024 * 1024);

  Future<String> _uploadPhoto(XFile image) async {
    final bytes = await image.readAsBytes();
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw const AccountException('Choose a team photo under 5 MB.');
    }
    final lowerName = image.name.toLowerCase();
    final contentType = lowerName.endsWith('.png')
        ? 'image/png'
        : lowerName.endsWith('.webp')
            ? 'image/webp'
            : 'image/jpeg';
    final id = '${DateTime.now().microsecondsSinceEpoch}'
        '${Random.secure().nextInt(1 << 32).toRadixString(16)}';
    final path = 'teamPhotoUploads/$_uid/$id';
    await _storage.ref(path).putData(
          bytes,
          SettableMetadata(contentType: contentType),
        );
    return path;
  }

  Future<void> _call(String name, Map<String, dynamic> data) async {
    await _functions.httpsCallable(name).call<void>(data);
  }

  Future<void> createTeam({
    required String name,
    required String state,
    required XFile photo,
  }) async {
    final path = await _uploadPhoto(photo);
    try {
      await _call('createTeam', {
        'name': name.trim(),
        'state': state.trim(),
        'photoPath': path,
      });
    } catch (_) {
      await _storage.ref(path).delete().catchError((Object _) {});
      rethrow;
    }
  }

  Future<void> editTeam({
    required String name,
    required String state,
    XFile? photo,
  }) async {
    final path = photo == null ? null : await _uploadPhoto(photo);
    try {
      await _call('editTeam', {
        'name': name.trim(),
        'state': state.trim(),
        if (path != null) 'photoPath': path,
      });
    } catch (_) {
      if (path != null) {
        await _storage.ref(path).delete().catchError((Object _) {});
      }
      rethrow;
    }
  }

  Future<void> joinTeam(String code) =>
      _call('joinTeam', {'code': code.trim()});
  Future<void> leaveTeam() => _call('leaveTeam', const {});
  Future<void> deleteTeam() => _call('deleteTeam', const {});
}
