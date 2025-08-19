CREATE TABLE `domas_multijob` (
  `id` int(10) UNSIGNED NOT NULL,
  `identifier` char(40) NOT NULL,
  `job` varchar(50) NOT NULL,
  `job_label` varchar(100) NOT NULL,
  `grade_level` tinyint(3) UNSIGNED NOT NULL,
  `grade_label` varchar(100) NOT NULL,
  `is_primary` tinyint(1) NOT NULL DEFAULT 0,
  `hired_at` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;