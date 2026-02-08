import 'package:flutter/material.dart';
import '../../models/profile.dart';
import '../../services/auth_service.dart';
import '../../widgets/error_dialog.dart';
import '../auth/login_screen.dart';
import '../auth/edit_profile_dialog.dart';
import 'dashboard_tab.dart';
import '../attendance/attendance_tab.dart';
import '../students/students_tab.dart';
import '../classes/classes_tab.dart';
import '../admin/teachers_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  final _authService = AuthService();
  Profile? _profile;
  bool _isLoading = true;

  List<Widget> get _tabs {
    if (_profile == null) return [const SizedBox()];
    final isManager = _authService.isManager(_profile);

    if (isManager) {
      return [
        const DashboardTab(isManager: true),
        const ClassesTab(canEdit: true),
        const StudentsTab(canEdit: true),
        const TeachersTab(),
      ];
    } else {
      return [
        const DashboardTab(isManager: false),
        const ClassesTab(canEdit: false),
        const StudentsTab(canEdit: false),
        const AttendanceTab(),
      ];
    }
  }

  List<NavigationDestination> get _navDestinations {
    if (_profile == null) return [];
    final isManager = _authService.isManager(_profile);

    if (isManager) {
      return const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard),
          label: 'Dashboard',
        ),
        NavigationDestination(
          icon: Icon(Icons.class_outlined),
          selectedIcon: Icon(Icons.class_),
          label: 'Classes',
        ),
        NavigationDestination(
          icon: Icon(Icons.people_outline),
          selectedIcon: Icon(Icons.people),
          label: 'Students',
        ),
        NavigationDestination(
          icon: Icon(Icons.admin_panel_settings_outlined),
          selectedIcon: Icon(Icons.admin_panel_settings),
          label: 'Manager',
        ),
      ];
    } else {
      return const [
        NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard),
          label: 'Dashboard',
        ),
        NavigationDestination(
          icon: Icon(Icons.class_outlined),
          selectedIcon: Icon(Icons.class_),
          label: 'Classes',
        ),
        NavigationDestination(
          icon: Icon(Icons.people_outline),
          selectedIcon: Icon(Icons.people),
          label: 'Students',
        ),
        NavigationDestination(
          icon: Icon(Icons.check_circle_outline),
          selectedIcon: Icon(Icons.check_circle),
          label: 'Attendance',
        ),
      ];
    }
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await _authService.getCurrentProfile();
    if (!mounted) return;
    setState(() {
      _profile = profile;
      _isLoading = false;
    });
    if (profile == null && mounted) {
      await _authService.signOut();
      showErrorDialog(
        context,
        title: 'Unable to Load Profile',
        message: 'Your account could not be loaded. Please sign in again.',
        isAuthError: false,
      );
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _authService.signOut();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      }
    }
  }

  Future<void> _openEditProfile() async {
    final profile = await _authService.getCurrentProfile();
    if (!mounted || profile == null) return;
    await showDialog(
      context: context,
      builder: (_) => EditProfileDialog(profile: profile),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _authService.isManager(_profile)
              ? 'Attendance App (Manager)'
              : 'Attendance App',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: _openEditProfile,
            tooltip: 'Edit profile',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _signOut,
            tooltip: 'Sign Out',
          ),
        ],
      ),
      body: _tabs[_currentIndex],
      bottomNavigationBar: _navDestinations.isEmpty
          ? null
          : NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (index) {
                setState(() => _currentIndex = index);
              },
              destinations: _navDestinations,
            ),
    );
  }
}
