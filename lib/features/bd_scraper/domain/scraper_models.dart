// Plain Dart models for the business-directory scraper. Kept hand-written to
// avoid build_runner churn — these only carry over from the backend JSON.

enum ScrapeJobStatus { queued, running, completed, failed, cancelled }

ScrapeJobStatus _parseJobStatus(String? s) {
  switch (s) {
    case 'QUEUED':
      return ScrapeJobStatus.queued;
    case 'RUNNING':
      return ScrapeJobStatus.running;
    case 'COMPLETED':
      return ScrapeJobStatus.completed;
    case 'FAILED':
      return ScrapeJobStatus.failed;
    case 'CANCELLED':
      return ScrapeJobStatus.cancelled;
    default:
      return ScrapeJobStatus.queued;
  }
}

enum ScrapedBusinessStatus { pending, approved, rejected, duplicate, claimed }

ScrapedBusinessStatus _parseSbStatus(String? s) {
  switch (s) {
    case 'PENDING':
      return ScrapedBusinessStatus.pending;
    case 'APPROVED':
      return ScrapedBusinessStatus.approved;
    case 'REJECTED':
      return ScrapedBusinessStatus.rejected;
    case 'DUPLICATE':
      return ScrapedBusinessStatus.duplicate;
    case 'CLAIMED':
      return ScrapedBusinessStatus.claimed;
    default:
      return ScrapedBusinessStatus.pending;
  }
}

String scrapedBusinessStatusToApi(ScrapedBusinessStatus s) {
  switch (s) {
    case ScrapedBusinessStatus.pending:
      return 'PENDING';
    case ScrapedBusinessStatus.approved:
      return 'APPROVED';
    case ScrapedBusinessStatus.rejected:
      return 'REJECTED';
    case ScrapedBusinessStatus.duplicate:
      return 'DUPLICATE';
    case ScrapedBusinessStatus.claimed:
      return 'CLAIMED';
  }
}

enum ScrapedEmailConfidence { scraped, guessed, verified, unknown }

ScrapedEmailConfidence _parseEmailConf(String? s) {
  switch (s) {
    case 'SCRAPED':
      return ScrapedEmailConfidence.scraped;
    case 'GUESSED':
      return ScrapedEmailConfidence.guessed;
    case 'VERIFIED':
      return ScrapedEmailConfidence.verified;
    default:
      return ScrapedEmailConfidence.unknown;
  }
}

class ScrapeJob {
  final String id;
  final String category;
  final String? locationState;
  final String? locationCity;
  final int targetCount;
  final ScrapeJobStatus status;
  final String? error;
  final int discoveredCount;
  final int extractedCount;
  final int savedCount;
  final int duplicateCount;
  final int braveQuotaUsed;
  final List<String> queriesUsed;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime createdAt;

  const ScrapeJob({
    required this.id,
    required this.category,
    required this.locationState,
    required this.locationCity,
    required this.targetCount,
    required this.status,
    required this.error,
    required this.discoveredCount,
    required this.extractedCount,
    required this.savedCount,
    required this.duplicateCount,
    required this.braveQuotaUsed,
    required this.queriesUsed,
    required this.startedAt,
    required this.completedAt,
    required this.createdAt,
  });

  factory ScrapeJob.fromJson(Map<String, dynamic> j) => ScrapeJob(
        id: j['id'] as String,
        category: j['category'] as String,
        locationState: j['locationState'] as String?,
        locationCity: j['locationCity'] as String?,
        targetCount: (j['targetCount'] as num?)?.toInt() ?? 25,
        status: _parseJobStatus(j['status'] as String?),
        error: j['error'] as String?,
        discoveredCount: (j['discoveredCount'] as num?)?.toInt() ?? 0,
        extractedCount: (j['extractedCount'] as num?)?.toInt() ?? 0,
        savedCount: (j['savedCount'] as num?)?.toInt() ?? 0,
        duplicateCount: (j['duplicateCount'] as num?)?.toInt() ?? 0,
        braveQuotaUsed: (j['braveQuotaUsed'] as num?)?.toInt() ?? 0,
        queriesUsed: (j['queriesUsed'] as List?)?.cast<String>() ?? const [],
        startedAt: j['startedAt'] != null ? DateTime.tryParse(j['startedAt'] as String) : null,
        completedAt: j['completedAt'] != null ? DateTime.tryParse(j['completedAt'] as String) : null,
        createdAt: DateTime.parse(j['createdAt'] as String),
      );
}

/// One email the scraper considered, with provenance + trust score.
class EmailCandidate {
  final String email;
  final String source; // scraped-mailto | scraped-text | guessed | import
  final double score;
  const EmailCandidate({required this.email, required this.source, required this.score});
  factory EmailCandidate.fromJson(Map<String, dynamic> j) => EmailCandidate(
        email: j['email'] as String? ?? '',
        source: j['source'] as String? ?? '',
        score: (j['score'] as num?)?.toDouble() ?? 0,
      );
}

/// A named person found on the site or in the import sheet.
class ScrapedContact {
  final String? name;
  final String? role;
  final String? email;
  final String? phone;
  const ScrapedContact({this.name, this.role, this.email, this.phone});
  factory ScrapedContact.fromJson(Map<String, dynamic> j) => ScrapedContact(
        name: j['name'] as String?,
        role: j['role'] as String?,
        email: j['email'] as String?,
        phone: j['phone'] as String?,
      );
  String get label => [name, role].whereType<String>().where((s) => s.isNotEmpty).join(' — ');
}

class ScrapedBusiness {
  final String id;
  final String businessName;
  final String? website;
  final String? primaryDomain;
  final String? email;
  final ScrapedEmailConfidence emailConfidence;
  final List<EmailCandidate> emailCandidates;
  final List<ScrapedContact> contacts;
  final String? phone;
  final List<String> altPhones;
  final Map<String, dynamic> socialLinks;
  final String? addressLine;
  final String? city;
  final String? state;
  final String? postalCode;
  final String country;
  final String? industry;
  final String? category;
  final String? description;
  final String? slogan;
  final String? logoUrl;
  final String? bannerUrl;
  final String? mission;
  final String? companyType;
  final String? yearsInBusiness; // founded year when extracted
  final List<String> servingAreas;
  final List<String> services;
  final List<String> products;
  final String sourceUrl;
  final String? sourceDirectory;
  final double confidence;
  final List<String> flags;
  final ScrapedBusinessStatus status;
  final String? rejectionReason;
  final String? businessId;
  final String scrapeJobId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ScrapedBusiness({
    required this.id,
    required this.businessName,
    required this.website,
    required this.primaryDomain,
    required this.email,
    required this.emailConfidence,
    this.emailCandidates = const [],
    this.contacts = const [],
    required this.phone,
    required this.altPhones,
    required this.socialLinks,
    required this.addressLine,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.country,
    required this.industry,
    required this.category,
    required this.description,
    this.slogan,
    this.logoUrl,
    this.bannerUrl,
    this.mission,
    this.companyType,
    this.yearsInBusiness,
    this.servingAreas = const [],
    required this.services,
    required this.products,
    required this.sourceUrl,
    required this.sourceDirectory,
    required this.confidence,
    required this.flags,
    required this.status,
    required this.rejectionReason,
    required this.businessId,
    required this.scrapeJobId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ScrapedBusiness.fromJson(Map<String, dynamic> j) => ScrapedBusiness(
        id: j['id'] as String,
        businessName: j['businessName'] as String? ?? '',
        website: j['website'] as String?,
        primaryDomain: j['primaryDomain'] as String?,
        email: j['email'] as String?,
        emailConfidence: _parseEmailConf(j['emailConfidence'] as String?),
        emailCandidates: (j['emailCandidates'] as List?)
                ?.whereType<Map>()
                .map((e) => EmailCandidate.fromJson(Map<String, dynamic>.from(e)))
                .toList() ??
            const [],
        contacts: (j['contacts'] as List?)
                ?.whereType<Map>()
                .map((e) => ScrapedContact.fromJson(Map<String, dynamic>.from(e)))
                .toList() ??
            const [],
        phone: j['phone'] as String?,
        altPhones: (j['altPhones'] as List?)?.cast<String>() ?? const [],
        socialLinks: (j['socialLinks'] as Map?)?.cast<String, dynamic>() ?? const {},
        addressLine: j['addressLine'] as String?,
        city: j['city'] as String?,
        state: j['state'] as String?,
        postalCode: j['postalCode'] as String?,
        country: (j['country'] as String?) ?? 'US',
        industry: j['industry'] as String?,
        category: j['category'] as String?,
        description: j['description'] as String?,
        slogan: j['slogan'] as String?,
        logoUrl: j['logoUrl'] as String?,
        bannerUrl: j['bannerUrl'] as String?,
        mission: j['mission'] as String?,
        companyType: j['companyType'] as String?,
        yearsInBusiness: j['yearsInBusiness'] as String?,
        servingAreas: (j['servingAreas'] as List?)?.cast<String>() ?? const [],
        services: (j['services'] as List?)?.cast<String>() ?? const [],
        products: (j['products'] as List?)?.cast<String>() ?? const [],
        sourceUrl: (j['sourceUrl'] as String?) ?? '',
        sourceDirectory: j['sourceDirectory'] as String?,
        confidence: (j['confidence'] as num?)?.toDouble() ?? 0,
        flags: (j['flags'] as List?)?.cast<String>() ?? const [],
        status: _parseSbStatus(j['status'] as String?),
        rejectionReason: j['rejectionReason'] as String?,
        businessId: j['businessId'] as String?,
        scrapeJobId: j['scrapeJobId'] as String,
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );
}

class PagedList<T> {
  final List<T> items;
  final int total;
  final int page;
  final int pageSize;

  const PagedList({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
  });
}

// ---------- CSV / GMB imports ----------

enum ScrapeImportStatus { pending, processing, completed, failed }

ScrapeImportStatus _parseImportStatus(String? s) {
  switch (s) {
    case 'PROCESSING':
      return ScrapeImportStatus.processing;
    case 'COMPLETED':
      return ScrapeImportStatus.completed;
    case 'FAILED':
      return ScrapeImportStatus.failed;
    default:
      return ScrapeImportStatus.pending;
  }
}

class ImportRowError {
  final int row;
  final String? companyName;
  final String reason;
  const ImportRowError({required this.row, this.companyName, required this.reason});
  factory ImportRowError.fromJson(Map<String, dynamic> j) => ImportRowError(
        row: (j['row'] as num?)?.toInt() ?? 0,
        companyName: j['companyName'] as String?,
        reason: j['reason'] as String? ?? '',
      );
}

class ScrapeImportBatch {
  final String id;
  final String fileName;
  final ScrapeImportStatus status;
  final int totalRows;
  final int queuedRows;
  final int invalidRows;
  final int duplicateRows;
  final List<ImportRowError> errorReport;
  final String? error;
  final DateTime createdAt;

  const ScrapeImportBatch({
    required this.id,
    required this.fileName,
    required this.status,
    required this.totalRows,
    required this.queuedRows,
    required this.invalidRows,
    required this.duplicateRows,
    required this.errorReport,
    required this.error,
    required this.createdAt,
  });

  factory ScrapeImportBatch.fromJson(Map<String, dynamic> j) => ScrapeImportBatch(
        id: j['id'] as String,
        fileName: j['fileName'] as String? ?? 'upload',
        status: _parseImportStatus(j['status'] as String?),
        totalRows: (j['totalRows'] as num?)?.toInt() ?? 0,
        queuedRows: (j['queuedRows'] as num?)?.toInt() ?? 0,
        invalidRows: (j['invalidRows'] as num?)?.toInt() ?? 0,
        duplicateRows: (j['duplicateRows'] as num?)?.toInt() ?? 0,
        errorReport: (j['errorReport'] as List?)
                ?.whereType<Map>()
                .map((e) => ImportRowError.fromJson(Map<String, dynamic>.from(e)))
                .toList() ??
            const [],
        error: j['error'] as String?,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
      );
}

/// Cheap live counters from GET /scraper/imports/:id/progress.
class ImportProgress {
  final String batchId;
  final ScrapeImportStatus status;
  final int jobsTotal;
  final int jobsCompleted;
  final int jobsFailed;
  final int jobsRunning;
  final int jobsQueued;
  final int recordsSaved;
  final int recordsWithEmail;
  final int recordsScrapedEmail;

  const ImportProgress({
    required this.batchId,
    required this.status,
    required this.jobsTotal,
    required this.jobsCompleted,
    required this.jobsFailed,
    required this.jobsRunning,
    required this.jobsQueued,
    required this.recordsSaved,
    required this.recordsWithEmail,
    required this.recordsScrapedEmail,
  });

  double get fraction => jobsTotal > 0 ? ((jobsCompleted + jobsFailed) / jobsTotal).clamp(0.0, 1.0) : 0.0;

  factory ImportProgress.fromJson(Map<String, dynamic> j) {
    final jobs = (j['jobs'] as Map?)?.cast<String, dynamic>() ?? const {};
    final records = (j['records'] as Map?)?.cast<String, dynamic>() ?? const {};
    int n(Map<String, dynamic> m, String k) => (m[k] as num?)?.toInt() ?? 0;
    return ImportProgress(
      batchId: j['batchId'] as String? ?? '',
      status: _parseImportStatus(j['status'] as String?),
      jobsTotal: n(jobs, 'total'),
      jobsCompleted: n(jobs, 'completed'),
      jobsFailed: n(jobs, 'failed'),
      jobsRunning: n(jobs, 'running'),
      jobsQueued: n(jobs, 'queued'),
      recordsSaved: n(records, 'saved'),
      recordsWithEmail: n(records, 'withEmail'),
      recordsScrapedEmail: n(records, 'scrapedEmail'),
    );
  }
}

class ScraperSource {
  final String id;       // "brave-directories" | "usa-spending" | "sam-gov"
  final String label;
  final bool ready;
  const ScraperSource({required this.id, required this.label, required this.ready});
  factory ScraperSource.fromJson(Map<String, dynamic> j) => ScraperSource(
        id: j['id'] as String,
        label: j['label'] as String? ?? j['id'] as String,
        ready: (j['ready'] as bool?) ?? true,
      );
}
