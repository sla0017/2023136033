import 'package:flutter/material.dart';

void main() {
  runApp(const CombinedApp());
}

// 1. 앱의 메인 테마와 시작 화면을 설정하는 최상위 위젯
class CombinedApp extends StatelessWidget {
  const CombinedApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Week 04 Navigation',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const MenuScreen(), // 시작 화면을 메인 메뉴로 설정
    );
  }
}

// 2. 두 개의 큰 박스가 있는 첫(메인) 화면
class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('메인 메뉴')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildMenuBox(
              context,
              title: '프로필 보기',
              icon: Icons.person,
              color: Colors.blue,
              targetScreen: const ProfileScreen(),
            ),
            const SizedBox(height: 24),
            _buildMenuBox(
              context,
              title: '오늘의 할 일',
              icon: Icons.check_box,
              color: Colors.green,
              targetScreen: const DashboardScreen(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuBox(
    BuildContext context, {
    required String title,
    required IconData icon,
    required Color color,
    required Widget targetScreen,
  }) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => targetScreen),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          border: Border.all(color: color, width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, size: 48, color: color),
            const SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------
// 3. 프로필 화면 (과제 요구사항 AC1 ~ AC3 적용)
// ---------------------------------------------------------
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('프로필')),

      // [배치·스크롤 위젯]
      // AC2 검증 시 화면 밖으로 내용이 넘어가도 에러 없이 스크롤이 가능하도록 ListView를 전체 뼈대로 사용했습니다.
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // ==========================================
          // TODO(AC1): 프로필 머리말 (아바타, 이름, 전공)
          // [설명] 보여 주기 위젯(Text, Icon, CircleAvatar)을 배치 위젯(Row, Column)과
          // 조합하여 가로/세로로 깔끔하게 정렬했습니다.
          // ==========================================
          Row(
            children: [
              const CircleAvatar(
                radius: 40,
                child: Icon(Icons.person, size: 40),
              ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '조성민',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: const [
                      Icon(Icons.school, size: 16, color: Colors.grey),
                      SizedBox(width: 4),
                      Text('컴퓨터소프트웨어학과', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ==========================================
          // TODO(AC2): 정보 카드 세 개 (관심 분야, 이번 주 목표, 연락 방법)
          // [설명] Card 위젯을 사용하여 연관된 정보들을 시각적인 상자로 묶었습니다.
          // 여러 개의 카드가 ListView 안에 배치되어 아래로 스크롤하여 확인할 수 있습니다.
          // ==========================================
          const Card(
            child: ListTile(
              leading: Icon(Icons.favorite),
              title: Text('관심 분야'),
              subtitle: Text('PM'),
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.flag),
              title: Text('이번 주 목표'),
              subtitle: Text('보여 주기 및 스크롤 위젯 마스터하기'),
            ),
          ),
          const Card(
            child: ListTile(
              leading: Icon(Icons.email),
              title: Text('연락 방법'),
              subtitle: Text('sla0017@g.shingu.ac.kr'),
            ),
          ),
          const SizedBox(height: 24),

          // ==========================================
          // TODO(AC3): 완료 버튼과 피드백 SnackBar
          // [설명] 사용자 클릭을 유도하는 동작 위젯(ElevatedButton)을 배치하고,
          // 클릭 시 화면 하단에 팝업 형태의 피드백 위젯(SnackBar)을 띄워 결과를 알립니다.
          // ==========================================
          ElevatedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('프로필을 확인했습니다'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------
// 4. 할 일 대시보드 화면
// ---------------------------------------------------------
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final List<Map<String, dynamic>> _tasks = [
    {'title': 'Flutter 배치 위젯 복습하기', 'isDone': true},
    {'title': '결정 근거표 작성하기', 'isDone': false},
    {'title': 'GitHub에 코드 푸시하기', 'isDone': false},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('오늘의 할 일')),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Row(
            children: const [
              Icon(Icons.calendar_today, color: Colors.blue, size: 28),
              SizedBox(width: 12),
              Text(
                '2026년 9월 28일',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(_tasks.length, (index) {
              return _buildTaskItem(index);
            }),
          ),
          const SizedBox(height: 40),
          ElevatedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('진도율이 저장되었습니다!'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
            child: const Padding(
              padding: EdgeInsets.all(12.0),
              child: Text('진도율 저장하기', style: TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskItem(int index) {
    final isDone = _tasks[index]['isDone'];
    final title = _tasks[index]['title'];

    return InkWell(
      onTap: () {
        setState(() {
          _tasks[index]['isDone'] = !isDone;
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0),
        child: Row(
          children: [
            Icon(
              isDone ? Icons.check_circle : Icons.radio_button_unchecked,
              color: isDone ? Colors.green : Colors.grey,
              size: 24,
            ),
            const SizedBox(width: 12),
            Text(title, style: const TextStyle(fontSize: 16)),
          ],
        ),
      ),
    );
  }
}
