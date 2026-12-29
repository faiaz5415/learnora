import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../common_widgets/app_card.dart';
import '../../../common_widgets/custom_button.dart';
import '../../../common_widgets/status_banner.dart';
import '../../../constants/app_colors.dart';
import '../../../constants/app_sizes.dart';
import '../../../constants/text_font_style.dart';
import '../../../helpers/di.dart';
import '../bloc/activity_list_cubit.dart';
import '../bloc/commerce_cubit.dart';
import '../model/commerce.dart';
import '../model/learning_course.dart';
import '../repository/commerce_repository.dart';
import 'certificate_pdf_screen.dart';
import 'widgets/activity_list_body.dart';
import 'widgets/student_action_tile.dart';
import 'widgets/student_detail_page.dart';

class CertificatesScreen extends StatelessWidget {
  const CertificatesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    if (!locator.isRegistered<CommerceRepository>()) {
      return const StudentDetailPage(
        title: 'Certificates',
        showSample: false,
        children: [StatusBanner(title: 'Certificates unavailable')],
      );
    }
    return BlocProvider(
      create: (_) => ActivityListCubit<RemoteCertificate>(
        locator<CommerceRepository>().certificates,
      )..load(),
      child: ActivityListBody<RemoteCertificate>(
        title: 'Certificates',
        emptyMessage:
            'Complete a course, then claim your certificate from its course overview.',
        icon: Icons.workspace_premium_outlined,
        header: Builder(
          builder: (context) => StudentActionTile(
            title: 'Verify a certificate',
            subtitle: 'Check an official certificate serial',
            icon: Icons.verified_outlined,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => const CertificateVerificationScreen(),
              ),
            ),
          ),
        ),
        itemBuilder: (context, item, busy) => StudentActionTile(
          title: item.identity.courseTitle,
          subtitle:
              'Issued ${MaterialLocalizations.of(context).formatMediumDate(item.identity.issuedAt.toLocal())}',
          icon: Icons.workspace_premium_outlined,
          onTap: busy
              ? null
              : () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => CertificateDetailScreen(certificate: item),
                  ),
                ),
        ),
      ),
    );
  }
}

class CertificatePreviewScreen extends StatelessWidget {
  const CertificatePreviewScreen({super.key, required this.course});
  final LearningCourse course;
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CommerceActionCubit<RemoteCertificate>(),
    child:
        BlocBuilder<
          CommerceActionCubit<RemoteCertificate>,
          CommerceActionState<RemoteCertificate>
        >(
          builder: (context, state) {
            final result = state.result;
            final available =
                course.isRemote && locator.isRegistered<CommerceRepository>();
            return StudentDetailPage(
              title: 'Course certificate',
              showSample: false,
              bottom: CustomButton(
                title: result == null
                    ? 'Claim certificate'
                    : 'View certificate',
                isLoading: state.busy,
                onPressed: !available || state.busy
                    ? null
                    : result != null
                    ? () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) =>
                              CertificateDetailScreen(certificate: result),
                        ),
                      )
                    : () => context
                          .read<CommerceActionCubit<RemoteCertificate>>()
                          .run(
                            () =>
                                locator<CommerceRepository>().claim(course.id),
                          ),
              ),
              children: [
                AppCard(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.workspace_premium_outlined,
                        size: 64,
                        color: AppColors.primary,
                      ),
                      const SizedBox(height: AppSizes.md),
                      Text(
                        course.title,
                        style: TextFontStyle.headline,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSizes.md),
                      Text(
                        result == null
                            ? 'Certificate of completion'
                            : 'Certificate issued',
                        style: TextFontStyle.sectionTitle,
                      ),
                    ],
                  ),
                ),
                if (result == null)
                  const StatusBanner(
                    title: 'Eligibility',
                    message:
                        'Every lesson must be completed. The server checks eligibility and issues the official certificate.',
                  ),
                if (result != null)
                  const StatusBanner(
                    title: 'Certificate issued',
                    message: 'Your official certificate is ready.',
                    tone: StatusTone.success,
                  ),
                if (state.error != null)
                  StatusBanner(title: state.error!, tone: StatusTone.error),
              ],
            );
          },
        ),
  );
}

class _CertificateIdentityCard extends StatelessWidget {
  const _CertificateIdentityCard({required this.identity});
  final CertificateIdentity identity;
  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Icon(
          Icons.workspace_premium_outlined,
          color: AppColors.primary,
          size: 60,
        ),
        const SizedBox(height: AppSizes.md),
        Text(
          'Certificate of completion',
          style: TextFontStyle.sectionTitle,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSizes.lg),
        Text(
          identity.studentName,
          style: TextFontStyle.headline,
          textAlign: TextAlign.center,
        ),
        Text(
          identity.courseTitle,
          style: TextFontStyle.cardTitle,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSizes.md),
        Text(
          'Instructor: ${identity.instructorName}',
          textAlign: TextAlign.center,
        ),
        Text(
          'Issued: ${MaterialLocalizations.of(context).formatMediumDate(identity.issuedAt.toLocal())}',
        ),
        const Divider(),
        const Text('Certificate serial'),
        SelectableText(identity.serial, style: TextFontStyle.bodyStrong),
      ],
    ),
  );
}

class CertificateDetailScreen extends StatelessWidget {
  const CertificateDetailScreen({super.key, required this.certificate});
  final RemoteCertificate certificate;
  @override
  Widget build(BuildContext context) => StudentDetailPage(
    title: 'Certificate',
    showSample: false,
    children: [
      _CertificateIdentityCard(identity: certificate.identity),
      CustomButton(
        title: 'Open certificate PDF',
        icon: Icons.picture_as_pdf_outlined,
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => CertificatePdfScreen(certificate: certificate),
          ),
        ),
      ),
      CustomButton(
        title: 'Verify certificate',
        variant: CustomButtonVariant.secondary,
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => CertificateVerificationScreen(
              serial: certificate.identity.serial,
            ),
          ),
        ),
      ),
    ],
  );
}

class CertificateVerificationScreen extends StatefulWidget {
  const CertificateVerificationScreen({super.key, this.serial = ''});
  final String serial;
  @override
  State<CertificateVerificationScreen> createState() =>
      _CertificateVerificationScreenState();
}

class _CertificateVerificationScreenState
    extends State<CertificateVerificationScreen> {
  late final TextEditingController _serial = TextEditingController(
    text: widget.serial,
  );
  @override
  void dispose() {
    _serial.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CommerceActionCubit<CertificateIdentity>(),
    child:
        BlocBuilder<
          CommerceActionCubit<CertificateIdentity>,
          CommerceActionState<CertificateIdentity>
        >(
          builder: (context, state) => StudentDetailPage(
            title: 'Verify certificate',
            showSample: false,
            children: [
              TextField(
                controller: _serial,
                enabled: !state.busy,
                decoration: const InputDecoration(
                  labelText: 'Certificate serial',
                ),
              ),
              CustomButton(
                title: 'Verify',
                isLoading: state.busy,
                onPressed: state.busy
                    ? null
                    : () {
                        final serial = _serial.text.trim();
                        if (serial.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Enter a certificate serial.'),
                            ),
                          );
                          return;
                        }
                        FocusScope.of(context).unfocus();
                        context
                            .read<CommerceActionCubit<CertificateIdentity>>()
                            .run(
                              () =>
                                  locator<CommerceRepository>().verify(serial),
                            );
                      },
              ),
              if (state.error != null)
                StatusBanner(title: state.error!, tone: StatusTone.error),
              if (state.result != null) ...[
                const StatusBanner(
                  title: 'Verified certificate',
                  message:
                      'The server confirmed the following certificate record.',
                  tone: StatusTone.success,
                ),
                _CertificateIdentityCard(identity: state.result!),
              ],
            ],
          ),
        ),
  );
}
