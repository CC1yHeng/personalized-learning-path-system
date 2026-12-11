-- =============================================================================
-- 个性化学习路径规划与进度追踪系统 - 数据库初始化建表脚本 (MySQL 8.0+)
-- 版本: V1.0
-- 字符集: utf8mb4 / utf8mb4_0900_ai_ci
-- 存储引擎: InnoDB
-- 表数量: 33 张（8 大数据域）
-- =============================================================================

CREATE DATABASE IF NOT EXISTS `personalized_learning_system`
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_0900_ai_ci;

USE `personalized_learning_system`;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- =============================================================================
-- 一、用户与权限域（2 张表）
-- =============================================================================

CREATE TABLE IF NOT EXISTS `sys_user` (
  `id`            BIGINT       NOT NULL AUTO_INCREMENT COMMENT '用户主键ID',
  `username`      VARCHAR(64)  NOT NULL COMMENT '登录账号',
  `password_hash` VARCHAR(128) NOT NULL COMMENT 'BCrypt加密密码哈希',
  `real_name`     VARCHAR(64)  NOT NULL COMMENT '真实姓名',
  `role`          VARCHAR(20)  NOT NULL COMMENT '角色: STUDENT/TEACHER/ADMIN',
  `email`         VARCHAR(128) DEFAULT NULL COMMENT '邮箱',
  `phone`         VARCHAR(20)  DEFAULT NULL COMMENT '手机号',
  `status`        TINYINT      NOT NULL DEFAULT 1 COMMENT '状态: 1-启用, 0-停用',
  `created_at`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_username` (`username`),
  KEY `idx_role_status` (`role`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='用户表';

CREATE TABLE IF NOT EXISTS `student_profile` (
  `id`                  BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `student_id`          BIGINT       NOT NULL COMMENT '学员ID(sys_user.id)',
  `advisor_teacher_id`  BIGINT       DEFAULT NULL COMMENT '指导教师ID(sys_user.id)',
  `learning_goal`       VARCHAR(255) DEFAULT NULL COMMENT '学习目标描述',
  `target_kp_ids`       JSON         DEFAULT NULL COMMENT '目标所需知识点ID列表(JSON数组)',
  `weekly_study_hours`  DECIMAL(5,1) NOT NULL DEFAULT 6.0 COMMENT '每周可投入学习时长(小时)',
  `learning_preference` VARCHAR(32)  NOT NULL DEFAULT 'BALANCED' COMMENT '学习偏好: VIDEO/DOC/PRACTICE/BALANCED',
  `entrance_assessed`   TINYINT      NOT NULL DEFAULT 0 COMMENT '是否完成入学测评: 0-否, 1-是',
  `created_at`          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_student_id` (`student_id`),
  KEY `idx_advisor_teacher` (`advisor_teacher_id`),
  CONSTRAINT `fk_profile_student` FOREIGN KEY (`student_id`) REFERENCES `sys_user` (`id`),
  CONSTRAINT `fk_profile_teacher` FOREIGN KEY (`advisor_teacher_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='学员画像与学习目标表';

-- =============================================================================
-- 二、课程与基础数据域（11 张表）
-- =============================================================================

CREATE TABLE IF NOT EXISTS `course` (
  `id`          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '课程ID',
  `course_code` VARCHAR(64)  NOT NULL COMMENT '课程编码',
  `title`       VARCHAR(128) NOT NULL COMMENT '课程名称',
  `description` TEXT         DEFAULT NULL COMMENT '课程简介',
  `difficulty`  VARCHAR(20)  NOT NULL DEFAULT 'BEGINNER' COMMENT '难度: BEGINNER/INTERMEDIATE/ADVANCED',
  `total_hours` DECIMAL(6,1) NOT NULL DEFAULT 0.0 COMMENT '课程总预计学时(小时)',
  `status`      TINYINT      NOT NULL DEFAULT 1 COMMENT '状态: 1-启用, 0-下架',
  `created_by`  BIGINT       DEFAULT NULL COMMENT '创建人ID',
  `created_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_course_code` (`course_code`),
  KEY `idx_course_status` (`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='课程表';

CREATE TABLE IF NOT EXISTS `chapter` (
  `id`              BIGINT       NOT NULL AUTO_INCREMENT COMMENT '章节ID',
  `course_id`       BIGINT       NOT NULL COMMENT '所属课程ID',
  `title`           VARCHAR(128) NOT NULL COMMENT '章节标题',
  `sort_order`      INT          NOT NULL DEFAULT 1 COMMENT '章内排序号',
  `estimated_hours` DECIMAL(5,1) NOT NULL DEFAULT 1.0 COMMENT '预计学时(小时)',
  `created_at`      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_chapter_course` (`course_id`, `sort_order`),
  CONSTRAINT `fk_chapter_course` FOREIGN KEY (`course_id`) REFERENCES `course` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='课程章节表';

CREATE TABLE IF NOT EXISTS `knowledge_point` (
  `id`          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '知识点ID',
  `kp_code`     VARCHAR(64)  NOT NULL COMMENT '知识点编码',
  `course_id`   BIGINT       NOT NULL COMMENT '所属课程ID',
  `name`        VARCHAR(128) NOT NULL COMMENT '知识点名称',
  `description` TEXT         DEFAULT NULL COMMENT '知识点说明',
  `difficulty`  VARCHAR(20)  NOT NULL DEFAULT 'BEGINNER' COMMENT '难度等级',
  `created_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_kp_code` (`kp_code`),
  KEY `idx_kp_course` (`course_id`),
  CONSTRAINT `fk_kp_course` FOREIGN KEY (`course_id`) REFERENCES `course` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='知识点表';

CREATE TABLE IF NOT EXISTS `kp_prerequisite` (
  `id`                 BIGINT   NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `kp_id`              BIGINT   NOT NULL COMMENT '当前知识点ID',
  `prerequisite_kp_id` BIGINT   NOT NULL COMMENT '前置先修知识点ID',
  `created_at`         DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_kp_prereq` (`kp_id`, `prerequisite_kp_id`),
  CONSTRAINT `fk_prereq_kp` FOREIGN KEY (`kp_id`) REFERENCES `knowledge_point` (`id`),
  CONSTRAINT `fk_prereq_target` FOREIGN KEY (`prerequisite_kp_id`) REFERENCES `knowledge_point` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='知识点先修依赖关系表';

CREATE TABLE IF NOT EXISTS `lesson` (
  `id`                BIGINT       NOT NULL AUTO_INCREMENT COMMENT '课时ID',
  `course_id`         BIGINT       NOT NULL COMMENT '所属课程ID',
  `chapter_id`        BIGINT       NOT NULL COMMENT '所属章节ID',
  `kp_id`             BIGINT       NOT NULL COMMENT '核心关联知识点ID',
  `title`             VARCHAR(128) NOT NULL COMMENT '课时标题',
  `sort_order`        INT          NOT NULL DEFAULT 1 COMMENT '课时排序号',
  `estimated_minutes` INT          NOT NULL DEFAULT 30 COMMENT '预计学习时长(分钟)',
  `created_at`        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_lesson_chapter` (`chapter_id`, `sort_order`),
  KEY `idx_lesson_kp` (`kp_id`),
  CONSTRAINT `fk_lesson_course` FOREIGN KEY (`course_id`) REFERENCES `course` (`id`),
  CONSTRAINT `fk_lesson_chapter` FOREIGN KEY (`chapter_id`) REFERENCES `chapter` (`id`),
  CONSTRAINT `fk_lesson_kp` FOREIGN KEY (`kp_id`) REFERENCES `knowledge_point` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='课时表';

CREATE TABLE IF NOT EXISTS `tag` (
  `id`         BIGINT      NOT NULL AUTO_INCREMENT COMMENT '标签ID',
  `name`       VARCHAR(64) NOT NULL COMMENT '标签名称',
  `category`   VARCHAR(32) NOT NULL DEFAULT 'GENERAL' COMMENT '标签分类: SKILL/CERT/TOPIC/GENERAL',
  `created_at` DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tag_name` (`name`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='内容标签表';

CREATE TABLE IF NOT EXISTS `content_tag_rel` (
  `id`          BIGINT      NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `target_type` VARCHAR(20) NOT NULL COMMENT '关联类型: COURSE/KP',
  `target_id`   BIGINT      NOT NULL COMMENT '课程ID或知识点ID',
  `tag_id`      BIGINT      NOT NULL COMMENT '标签ID',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_content_tag` (`target_type`, `target_id`, `tag_id`),
  KEY `idx_tag_id` (`tag_id`),
  CONSTRAINT `fk_rel_tag` FOREIGN KEY (`tag_id`) REFERENCES `tag` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='课程与知识点标签关联表';

CREATE TABLE IF NOT EXISTS `learning_resource` (
  `id`            BIGINT       NOT NULL AUTO_INCREMENT COMMENT '资源ID',
  `kp_id`         BIGINT       NOT NULL COMMENT '关联知识点ID',
  `lesson_id`     BIGINT       DEFAULT NULL COMMENT '关联课时ID(可选)',
  `resource_type` VARCHAR(20)  NOT NULL COMMENT '类型: VIDEO/DOCUMENT/QUESTION_BANK',
  `title`         VARCHAR(128) NOT NULL COMMENT '资源标题',
  `resource_url`  VARCHAR(500) NOT NULL COMMENT '资源存储路径或访问URL',
  `file_size`     BIGINT       DEFAULT 0 COMMENT '文件大小(字节)',
  `uploaded_by`   BIGINT       DEFAULT NULL COMMENT '上传人ID',
  `created_at`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '上传时间',
  PRIMARY KEY (`id`),
  KEY `idx_res_kp` (`kp_id`),
  KEY `idx_res_lesson` (`lesson_id`),
  CONSTRAINT `fk_res_kp` FOREIGN KEY (`kp_id`) REFERENCES `knowledge_point` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='学习资源表';

CREATE TABLE IF NOT EXISTS `question` (
  `id`             BIGINT       NOT NULL AUTO_INCREMENT COMMENT '题目ID',
  `kp_id`          BIGINT       NOT NULL COMMENT '所属知识点ID',
  `question_type`  VARCHAR(20)  NOT NULL COMMENT '题型: SINGLE_CHOICE/MULTI_CHOICE/FILL_BLANK',
  `stem`           TEXT         NOT NULL COMMENT '题干内容',
  `options_json`   JSON         DEFAULT NULL COMMENT '选项JSON(选择题使用)',
  `correct_answer` VARCHAR(255) NOT NULL COMMENT '标准答案(填空题支持|分隔别名)',
  `score`          DECIMAL(5,2) NOT NULL DEFAULT 10.00 COMMENT '默认分值',
  `difficulty`     VARCHAR(20)  NOT NULL DEFAULT 'MEDIUM' COMMENT '难度: EASY/MEDIUM/HARD',
  `usage_scope`    VARCHAR(20)  NOT NULL DEFAULT 'ALL' COMMENT '用途: ENTRANCE/QUIZ/STAGE/ALL',
  `status`         TINYINT      NOT NULL DEFAULT 1 COMMENT '状态: 1-启用, 0-停用',
  `created_at`     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`id`),
  KEY `idx_q_kp_scope` (`kp_id`, `usage_scope`, `status`),
  CONSTRAINT `fk_question_kp` FOREIGN KEY (`kp_id`) REFERENCES `knowledge_point` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='题库表';

CREATE TABLE IF NOT EXISTS `path_template` (
  `id`              BIGINT       NOT NULL AUTO_INCREMENT COMMENT '模板ID',
  `template_name`   VARCHAR(128) NOT NULL COMMENT '模板名称',
  `target_audience` VARCHAR(128) DEFAULT NULL COMMENT '适用学员群体',
  `description`     TEXT         DEFAULT NULL COMMENT '模板说明',
  `total_hours`     DECIMAL(6,1) NOT NULL DEFAULT 0.0 COMMENT '模板总预计学时',
  `status`          TINYINT      NOT NULL DEFAULT 1 COMMENT '状态: 1-启用, 0-停用',
  `created_by`      BIGINT       DEFAULT NULL COMMENT '创建人ID',
  `created_at`      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='路径模板主表';

CREATE TABLE IF NOT EXISTS `path_template_item` (
  `id`                BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `template_id`       BIGINT       NOT NULL COMMENT '模板ID',
  `stage_no`          INT          NOT NULL DEFAULT 1 COMMENT '阶段序号',
  `stage_name`        VARCHAR(128) NOT NULL COMMENT '阶段名称',
  `course_id`         BIGINT       NOT NULL COMMENT '课程ID',
  `chapter_id`        BIGINT       DEFAULT NULL COMMENT '章节ID',
  `lesson_id`         BIGINT       DEFAULT NULL COMMENT '课时ID',
  `kp_id`             BIGINT       NOT NULL COMMENT '知识点ID',
  `sort_order`        INT          NOT NULL DEFAULT 1 COMMENT '项排序号',
  `estimated_minutes` INT          NOT NULL DEFAULT 30 COMMENT '预计学时(分钟)',
  PRIMARY KEY (`id`),
  KEY `idx_tpl_stage` (`template_id`, `stage_no`, `sort_order`),
  CONSTRAINT `fk_tpl_item_tpl` FOREIGN KEY (`template_id`) REFERENCES `path_template` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='路径模板明细表';

-- =============================================================================
-- 三、测评与掌握度域（4 张表）
-- =============================================================================

CREATE TABLE IF NOT EXISTS `assessment_record` (
  `id`              BIGINT       NOT NULL AUTO_INCREMENT COMMENT '测评记录ID',
  `student_id`      BIGINT       NOT NULL COMMENT '学员ID',
  `assessment_type` VARCHAR(20)  NOT NULL COMMENT '类型: ENTRANCE-入学测评, STAGE-阶段测评',
  `path_id`         BIGINT       DEFAULT NULL COMMENT '关联路径ID(阶段测评必填)',
  `stage_id`        BIGINT       DEFAULT NULL COMMENT '关联阶段ID(阶段测评必填)',
  `round_no`        INT          NOT NULL DEFAULT 1 COMMENT '测评轮次(保留历史不覆盖)',
  `total_score`     DECIMAL(5,2) NOT NULL DEFAULT 100.00 COMMENT '满分',
  `obtained_score`  DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT '实得分',
  `pass_score`      DECIMAL(5,2) NOT NULL DEFAULT 60.00 COMMENT '达标分数线',
  `is_passed`       TINYINT      NOT NULL DEFAULT 0 COMMENT '是否达标: 1-达标, 0-未达标',
  `replan_applied`  TINYINT      NOT NULL DEFAULT 0 COMMENT '是否已触发路径重排(单次生效锁): 0-否, 1-是',
  `idempotency_key` VARCHAR(64)  DEFAULT NULL COMMENT '幂等提交键(防重复提交)',
  `submitted_at`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '提交时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_assess_idem` (`idempotency_key`),
  KEY `idx_assess_student` (`student_id`, `assessment_type`),
  KEY `idx_assess_stage` (`stage_id`, `round_no`),
  CONSTRAINT `fk_assess_student` FOREIGN KEY (`student_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='入学与阶段测评记录表';

CREATE TABLE IF NOT EXISTS `assessment_answer` (
  `id`             BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `assessment_id`  BIGINT       NOT NULL COMMENT '测评记录ID',
  `question_id`    BIGINT       NOT NULL COMMENT '题目ID',
  `kp_id`          BIGINT       NOT NULL COMMENT '冗余知识点ID便于聚合',
  `student_answer` VARCHAR(255) DEFAULT NULL COMMENT '学员作答内容',
  `is_correct`     TINYINT      NOT NULL DEFAULT 0 COMMENT '是否正确: 1-对, 0-错',
  `obtained_score` DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT '本题得分',
  PRIMARY KEY (`id`),
  KEY `idx_ans_assess` (`assessment_id`),
  CONSTRAINT `fk_ans_assess` FOREIGN KEY (`assessment_id`) REFERENCES `assessment_record` (`id`),
  CONSTRAINT `fk_ans_question` FOREIGN KEY (`question_id`) REFERENCES `question` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='测评作答明细表';

CREATE TABLE IF NOT EXISTS `assessment_kp_score` (
  `id`            BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `assessment_id` BIGINT       NOT NULL COMMENT '测评记录ID',
  `student_id`    BIGINT       NOT NULL COMMENT '学员ID',
  `kp_id`         BIGINT       NOT NULL COMMENT '知识点ID',
  `mastery_score` DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT '本次测评该知识点掌握度(0-100)',
  `created_at`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '记录时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_assess_kp` (`assessment_id`, `kp_id`),
  KEY `idx_stu_kp_hist` (`student_id`, `kp_id`, `created_at`),
  CONSTRAINT `fk_aks_assess` FOREIGN KEY (`assessment_id`) REFERENCES `assessment_record` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='历次测评知识点掌握度快照表';

CREATE TABLE IF NOT EXISTS `student_kp_mastery` (
  `id`                 BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `student_id`         BIGINT       NOT NULL COMMENT '学员ID',
  `kp_id`              BIGINT       NOT NULL COMMENT '知识点ID',
  `mastery_score`      DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT '当前最新掌握度(0-100)',
  `last_assessment_id` BIGINT       DEFAULT NULL COMMENT '最近更新来源测评ID',
  `updated_at`         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_stu_kp` (`student_id`, `kp_id`),
  KEY `idx_kp_score` (`kp_id`, `mastery_score`),
  CONSTRAINT `fk_skm_student` FOREIGN KEY (`student_id`) REFERENCES `sys_user` (`id`),
  CONSTRAINT `fk_skm_kp` FOREIGN KEY (`kp_id`) REFERENCES `knowledge_point` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='学员当前知识点掌握度表';

-- =============================================================================
-- 四、学习路径与留痕域（5 张表）
-- =============================================================================

CREATE TABLE IF NOT EXISTS `learning_path` (
  `id`                    BIGINT       NOT NULL AUTO_INCREMENT COMMENT '路径主键ID',
  `student_id`            BIGINT       NOT NULL COMMENT '所属学员ID',
  `template_id`           BIGINT       DEFAULT NULL COMMENT '派生来源模板ID',
  `title`                 VARCHAR(128) NOT NULL COMMENT '路径标题',
  `version`               INT          NOT NULL DEFAULT 1 COMMENT '版本号(重排/重大调整递增)',
  `status`                VARCHAR(20)  NOT NULL DEFAULT 'DRAFT' COMMENT '状态: DRAFT/PENDING_REVIEW/ACTIVE/ADJUSTING/ARCHIVED',
  `source_type`           VARCHAR(20)  NOT NULL DEFAULT 'AUTO' COMMENT '来源: AUTO/TEMPLATE/REPLAN',
  `total_estimated_hours` DECIMAL(6,1) NOT NULL DEFAULT 0.0 COMMENT '总预计学时(小时)',
  `is_current`            TINYINT      NOT NULL DEFAULT 1 COMMENT '是否当前主路径: 1-是, 0-历史版本',
  `reviewed_by`           BIGINT       DEFAULT NULL COMMENT '审核教师ID',
  `reviewed_at`           DATETIME     DEFAULT NULL COMMENT '审核时间',
  `created_at`            DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`            DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_path_student_status` (`student_id`, `status`),
  KEY `idx_path_student_current` (`student_id`, `is_current`),
  CONSTRAINT `fk_path_student` FOREIGN KEY (`student_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='个性化学习路径主表';

CREATE TABLE IF NOT EXISTS `learning_path_stage` (
  `id`                 BIGINT       NOT NULL AUTO_INCREMENT COMMENT '阶段ID',
  `path_id`            BIGINT       NOT NULL COMMENT '所属路径ID',
  `stage_no`           INT          NOT NULL COMMENT '阶段序号(从1开始)',
  `stage_name`         VARCHAR(128) NOT NULL COMMENT '阶段名称',
  `estimated_hours`    DECIMAL(5,1) NOT NULL DEFAULT 0.0 COMMENT '阶段预计学时(小时)',
  `pass_score`         DECIMAL(5,2) NOT NULL DEFAULT 70.00 COMMENT '阶段测评达标线',
  `planned_start_date` DATE         DEFAULT NULL COMMENT '计划开始日期',
  `planned_end_date`   DATE         DEFAULT NULL COMMENT '计划完成日期',
  `status`             VARCHAR(24)  NOT NULL DEFAULT 'NOT_STARTED' COMMENT '状态: NOT_STARTED/IN_PROGRESS/PENDING_ASSESSMENT/PASSED',
  `created_at`         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_path_stage_no` (`path_id`, `stage_no`),
  CONSTRAINT `fk_stage_path` FOREIGN KEY (`path_id`) REFERENCES `learning_path` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='学习路径阶段表';

CREATE TABLE IF NOT EXISTS `learning_path_item` (
  `id`                BIGINT      NOT NULL AUTO_INCREMENT COMMENT '学习项ID',
  `path_id`           BIGINT      NOT NULL COMMENT '所属路径ID',
  `stage_id`          BIGINT      NOT NULL COMMENT '所属阶段ID',
  `course_id`         BIGINT      NOT NULL COMMENT '课程ID',
  `chapter_id`        BIGINT      NOT NULL COMMENT '章节ID',
  `lesson_id`         BIGINT      NOT NULL COMMENT '课时ID',
  `kp_id`             BIGINT      NOT NULL COMMENT '知识点ID',
  `sort_order`        INT         NOT NULL DEFAULT 1 COMMENT '阶段内学习顺序',
  `estimated_minutes` INT         NOT NULL DEFAULT 30 COMMENT '预计学时(分钟)',
  `priority_tag`      VARCHAR(24) NOT NULL DEFAULT 'NORMAL' COMMENT '标签: WEAK_REINFORCE/GOAL_CORE/NORMAL',
  `is_required`       TINYINT     NOT NULL DEFAULT 1 COMMENT '是否必学: 1-必学, 0-选修',
  `status`            VARCHAR(20) NOT NULL DEFAULT 'PENDING' COMMENT '完成状态: PENDING/COMPLETED',
  `created_at`        DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_at`        DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  KEY `idx_item_stage_sort` (`stage_id`, `sort_order`),
  KEY `idx_item_path_lesson` (`path_id`, `lesson_id`),
  CONSTRAINT `fk_item_path` FOREIGN KEY (`path_id`) REFERENCES `learning_path` (`id`),
  CONSTRAINT `fk_item_stage` FOREIGN KEY (`stage_id`) REFERENCES `learning_path_stage` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='学习路径学习项明细表';

CREATE TABLE IF NOT EXISTS `path_adjust_request` (
  `id`               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '申请ID',
  `path_id`          BIGINT       NOT NULL COMMENT '关联路径ID',
  `student_id`       BIGINT       NOT NULL COMMENT '申请学员ID',
  `teacher_id`       BIGINT       NOT NULL COMMENT '审批教师ID',
  `request_reason`   VARCHAR(500) NOT NULL COMMENT '调整理由',
  `proposed_changes` JSON         NOT NULL COMMENT '期望调整内容(JSON)',
  `status`           VARCHAR(20)  NOT NULL DEFAULT 'PENDING' COMMENT '状态: PENDING/APPROVED/REJECTED',
  `review_comment`   VARCHAR(500) DEFAULT NULL COMMENT '教师审批意见',
  `reviewed_at`      DATETIME     DEFAULT NULL COMMENT '审批时间',
  `created_at`       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '申请时间',
  PRIMARY KEY (`id`),
  KEY `idx_req_teacher_status` (`teacher_id`, `status`),
  KEY `idx_req_path` (`path_id`),
  CONSTRAINT `fk_req_path` FOREIGN KEY (`path_id`) REFERENCES `learning_path` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='学员路径调整申请表';

CREATE TABLE IF NOT EXISTS `path_change_log` (
  `id`              BIGINT       NOT NULL AUTO_INCREMENT COMMENT '日志ID',
  `path_id`         BIGINT       NOT NULL COMMENT '关联路径ID',
  `student_id`      BIGINT       NOT NULL COMMENT '关联学员ID',
  `action_type`     VARCHAR(32)  NOT NULL COMMENT '动作: GENERATE/SUBMIT_REVIEW/APPROVE/REJECT/TEACHER_ADJUST/STUDENT_REQUEST_APPLY/AUTO_REPLAN/ARCHIVE',
  `operator_id`     BIGINT       NOT NULL DEFAULT 0 COMMENT '操作人ID(系统自动为0)',
  `operator_role`   VARCHAR(20)  NOT NULL COMMENT '操作者角色: SYSTEM/TEACHER/STUDENT/ADMIN',
  `from_status`     VARCHAR(20)  DEFAULT NULL COMMENT '变更前状态',
  `to_status`       VARCHAR(20)  NOT NULL COMMENT '变更后状态',
  `change_summary`  VARCHAR(500) NOT NULL COMMENT '变更摘要说明',
  `before_snapshot` JSON         DEFAULT NULL COMMENT '变更前路径快照',
  `after_snapshot`  JSON         DEFAULT NULL COMMENT '变更后路径快照',
  `created_at`      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '操作时间',
  PRIMARY KEY (`id`),
  KEY `idx_log_path_time` (`path_id`, `created_at`),
  KEY `idx_log_student` (`student_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='学习路径生成、审核与调整留痕日志表';

-- =============================================================================
-- 五、学习行为与三级进度域（6 张表）
-- =============================================================================

CREATE TABLE IF NOT EXISTS `study_checkin` (
  `id`            BIGINT       NOT NULL AUTO_INCREMENT COMMENT '打卡ID',
  `student_id`    BIGINT       NOT NULL COMMENT '学员ID',
  `path_id`       BIGINT       NOT NULL COMMENT '路径ID',
  `stage_id`      BIGINT       NOT NULL COMMENT '阶段ID',
  `lesson_id`     BIGINT       NOT NULL COMMENT '课时ID',
  `kp_id`         BIGINT       NOT NULL COMMENT '知识点ID',
  `checkin_date`  DATE         NOT NULL COMMENT '打卡日期',
  `study_minutes` INT          NOT NULL DEFAULT 30 COMMENT '本次学习时长(分钟)',
  `note`          VARCHAR(500) DEFAULT NULL COMMENT '学习心得',
  `created_at`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '打卡时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_checkin_dedup` (`student_id`, `lesson_id`, `checkin_date`),
  KEY `idx_checkin_student_date` (`student_id`, `checkin_date`),
  CONSTRAINT `fk_checkin_student` FOREIGN KEY (`student_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='学习打卡记录表(同日同课时防重)';

CREATE TABLE IF NOT EXISTS `learning_task_submission` (
  `id`                 BIGINT       NOT NULL AUTO_INCREMENT COMMENT '提交ID',
  `student_id`         BIGINT       NOT NULL COMMENT '学员ID',
  `path_id`            BIGINT       NOT NULL COMMENT '路径ID',
  `stage_id`           BIGINT       NOT NULL COMMENT '阶段ID',
  `lesson_id`          BIGINT       NOT NULL COMMENT '课时ID',
  `kp_id`              BIGINT       NOT NULL COMMENT '知识点ID',
  `task_type`          VARCHAR(20)  NOT NULL COMMENT '类型: HOMEWORK-作业, QUIZ-测验',
  `total_questions`    INT          NOT NULL DEFAULT 0 COMMENT '总题数(测验)',
  `correct_questions`  INT          NOT NULL DEFAULT 0 COMMENT '答对题数(测验)',
  `score`              DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT '得分(测验自动判分)',
  `answer_detail_json` JSON         DEFAULT NULL COMMENT '答题明细或作业文本(JSON)',
  `attachment_url`     VARCHAR(500) DEFAULT NULL COMMENT '作业附件地址',
  `idempotency_key`    VARCHAR(64)  DEFAULT NULL COMMENT '提交幂等键(防重复提交)',
  `submitted_at`       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '提交时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_sub_idem` (`idempotency_key`),
  KEY `idx_sub_student_lesson` (`student_id`, `lesson_id`, `task_type`),
  CONSTRAINT `fk_sub_student` FOREIGN KEY (`student_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='作业与测验提交记录表';

CREATE TABLE IF NOT EXISTS `progress_lesson` (
  `id`                  BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `student_id`          BIGINT       NOT NULL COMMENT '学员ID',
  `path_id`             BIGINT       NOT NULL COMMENT '路径ID',
  `lesson_id`           BIGINT       NOT NULL COMMENT '课时ID',
  `chapter_id`          BIGINT       NOT NULL COMMENT '章节ID',
  `kp_id`               BIGINT       NOT NULL COMMENT '知识点ID',
  `status`              VARCHAR(20)  NOT NULL DEFAULT 'NOT_STARTED' COMMENT '状态: NOT_STARTED/IN_PROGRESS/COMPLETED',
  `completion_pct`      DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT '课时完成百分比(0-100)',
  `total_study_minutes` INT          NOT NULL DEFAULT 0 COMMENT '累计学习分钟数',
  `best_quiz_score`     DECIMAL(5,2) DEFAULT NULL COMMENT '课时测验最高分',
  `last_study_at`       DATETIME     DEFAULT NULL COMMENT '最近学习时间',
  `updated_at`          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_prog_lesson` (`student_id`, `path_id`, `lesson_id`),
  KEY `idx_pl_chapter` (`student_id`, `path_id`, `chapter_id`),
  KEY `idx_pl_kp` (`student_id`, `path_id`, `kp_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='课时级进度表(一级细粒度)';

CREATE TABLE IF NOT EXISTS `progress_chapter` (
  `id`                BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `student_id`        BIGINT       NOT NULL COMMENT '学员ID',
  `path_id`           BIGINT       NOT NULL COMMENT '路径ID',
  `course_id`         BIGINT       NOT NULL COMMENT '课程ID',
  `chapter_id`        BIGINT       NOT NULL COMMENT '章节ID',
  `completed_lessons` INT          NOT NULL DEFAULT 0 COMMENT '已完成课时数',
  `total_lessons`     INT          NOT NULL DEFAULT 0 COMMENT '路径中该章节总课时数',
  `completion_pct`    DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT '章节完成百分比(0-100)',
  `updated_at`        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_prog_chapter` (`student_id`, `path_id`, `chapter_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='章节级进度表(二级汇总)';

CREATE TABLE IF NOT EXISTS `progress_kp` (
  `id`                    BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键ID',
  `student_id`            BIGINT       NOT NULL COMMENT '学员ID',
  `path_id`               BIGINT       NOT NULL COMMENT '路径ID',
  `kp_id`                 BIGINT       NOT NULL COMMENT '知识点ID',
  `completed_lessons`     INT          NOT NULL DEFAULT 0 COMMENT '已完成关联课时数',
  `total_lessons`         INT          NOT NULL DEFAULT 0 COMMENT '路径中关联总课时数',
  `completion_pct`        DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT '知识点学习完成度(0-100)',
  `current_mastery_score` DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT '当前掌握度得分',
  `updated_at`            DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_prog_kp` (`student_id`, `path_id`, `kp_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='知识点级进度表(三级汇总)';

CREATE TABLE IF NOT EXISTS `learning_report` (
  `id`                BIGINT       NOT NULL AUTO_INCREMENT COMMENT '报告ID',
  `student_id`        BIGINT       NOT NULL COMMENT '学员ID',
  `path_id`           BIGINT       NOT NULL COMMENT '路径ID',
  `report_type`       VARCHAR(16)  NOT NULL COMMENT '类型: WEEKLY-周报, MONTHLY-月报',
  `period_start`      DATE         NOT NULL COMMENT '统计周期开始日',
  `period_end`        DATE         NOT NULL COMMENT '统计周期结束日',
  `checkin_days`      INT          NOT NULL DEFAULT 0 COMMENT '周期打卡天数',
  `study_minutes`     INT          NOT NULL DEFAULT 0 COMMENT '周期学习总分钟数',
  `completed_lessons` INT          NOT NULL DEFAULT 0 COMMENT '周期新增完成课时数',
  `overall_progress`  DECIMAL(5,2) NOT NULL DEFAULT 0.00 COMMENT '期末总体进度(%)',
  `trend_data_json`   JSON         DEFAULT NULL COMMENT '每日学习趋势图表数据(JSON)',
  `weak_kps_json`     JSON         DEFAULT NULL COMMENT '薄弱知识点列表(JSON)',
  `created_at`        DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '生成时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_report_period` (`student_id`, `report_type`, `period_start`, `period_end`),
  KEY `idx_report_student` (`student_id`, `report_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='周报与月报学习报告表';

-- =============================================================================
-- 六、预警与干预域（3 张表）
-- =============================================================================

CREATE TABLE IF NOT EXISTS `warning_rule` (
  `id`              BIGINT       NOT NULL AUTO_INCREMENT COMMENT '规则ID',
  `rule_code`       VARCHAR(64)  NOT NULL COMMENT '规则编码: CONSECUTIVE_INACTIVE_DAYS / PROGRESS_BEHIND_PCT',
  `rule_name`       VARCHAR(128) NOT NULL COMMENT '规则名称',
  `threshold_value` DECIMAL(6,2) NOT NULL COMMENT '触发阈值(如3天、20%)',
  `unit`            VARCHAR(20)  NOT NULL COMMENT '单位: DAYS/PERCENT',
  `warning_level`   VARCHAR(16)  NOT NULL DEFAULT 'MEDIUM' COMMENT '级别: LOW/MEDIUM/HIGH',
  `enabled`         TINYINT      NOT NULL DEFAULT 1 COMMENT '是否启用: 1-启用, 0-停用',
  `updated_by`      BIGINT       DEFAULT NULL COMMENT '最后配置管理员ID',
  `updated_at`      DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_rule_code` (`rule_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='进度预警规则配置表';

CREATE TABLE IF NOT EXISTS `warning_record` (
  `id`               BIGINT       NOT NULL AUTO_INCREMENT COMMENT '预警记录ID',
  `student_id`       BIGINT       NOT NULL COMMENT '触发学员ID',
  `teacher_id`       BIGINT       DEFAULT NULL COMMENT '责任指导教师ID',
  `path_id`          BIGINT       NOT NULL COMMENT '关联路径ID',
  `rule_id`          BIGINT       NOT NULL COMMENT '触发规则ID',
  `trigger_reason`   VARCHAR(500) NOT NULL COMMENT '触发原因详述',
  `trigger_value`    DECIMAL(6,2) DEFAULT NULL COMMENT '触发时实际指标值',
  `status`           VARCHAR(20)  NOT NULL DEFAULT 'PENDING' COMMENT '状态: PENDING-待处理/PROCESSING-处理中/RESOLVED-已处理',
  `active_dedup_key` VARCHAR(100) DEFAULT NULL COMMENT '未闭环去重键({student_id}:{rule_id}:ACTIVE), 已处理置NULL',
  `triggered_at`     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '触发时间',
  `resolved_at`      DATETIME     DEFAULT NULL COMMENT '闭环完成时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_warning_active_dedup` (`active_dedup_key`),
  KEY `idx_warn_teacher_status` (`teacher_id`, `status`),
  KEY `idx_warn_student` (`student_id`, `triggered_at`),
  CONSTRAINT `fk_warn_rule` FOREIGN KEY (`rule_id`) REFERENCES `warning_rule` (`id`),
  CONSTRAINT `fk_warn_student` FOREIGN KEY (`student_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='进度预警记录表(未闭环防重推送)';

CREATE TABLE IF NOT EXISTS `warning_intervention` (
  `id`                  BIGINT       NOT NULL AUTO_INCREMENT COMMENT '干预记录ID',
  `warning_id`          BIGINT       NOT NULL COMMENT '关联预警记录ID',
  `teacher_id`          BIGINT       NOT NULL COMMENT '处理教师ID',
  `action_type`         VARCHAR(24)  NOT NULL COMMENT '干预方式: COMMENT-批注辅导/ADJUST_PATH-调整路径/OFFLINE_TALK-已线下沟通',
  `content`             TEXT         NOT NULL COMMENT '干预内容与辅导批注',
  `related_path_log_id` BIGINT       DEFAULT NULL COMMENT '若触发路径调整,关联path_change_log.id',
  `created_at`          DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '处理时间',
  PRIMARY KEY (`id`),
  KEY `idx_interv_warning` (`warning_id`),
  CONSTRAINT `fk_interv_warning` FOREIGN KEY (`warning_id`) REFERENCES `warning_record` (`id`),
  CONSTRAINT `fk_interv_teacher` FOREIGN KEY (`teacher_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='教师预警干预处理留痕表';

-- =============================================================================
-- 七、结业与归档域（1 张表）
-- =============================================================================

CREATE TABLE IF NOT EXISTS `graduation_archive` (
  `id`                     BIGINT       NOT NULL AUTO_INCREMENT COMMENT '档案ID',
  `archive_no`             VARCHAR(64)  NOT NULL COMMENT '结业档案编号',
  `student_id`             BIGINT       NOT NULL COMMENT '学员ID',
  `path_id`                BIGINT       NOT NULL COMMENT '结业路径ID',
  `total_study_hours`      DECIMAL(7,1) NOT NULL DEFAULT 0.0 COMMENT '累计总学时(小时)',
  `overall_completion_pct` DECIMAL(5,2) NOT NULL DEFAULT 100.00 COMMENT '最终完课率(%)',
  `stage_scores_json`      JSON         NOT NULL COMMENT '各阶段测评成绩汇总(JSON)',
  `final_mastery_json`     JSON         NOT NULL COMMENT '结业时知识点掌握度快照(JSON)',
  `warning_count`          INT          NOT NULL DEFAULT 0 COMMENT '培养期内预警总次数',
  `summary_comment`        TEXT         DEFAULT NULL COMMENT '系统/教师结业评语',
  `archive_status`         VARCHAR(20)  NOT NULL DEFAULT 'ARCHIVED' COMMENT '归档状态: ARCHIVED',
  `graduated_at`           DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '结业归档时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_archive_no` (`archive_no`),
  UNIQUE KEY `uk_archive_path` (`path_id`),
  KEY `idx_archive_student` (`student_id`),
  CONSTRAINT `fk_archive_student` FOREIGN KEY (`student_id`) REFERENCES `sys_user` (`id`),
  CONSTRAINT `fk_archive_path` FOREIGN KEY (`path_id`) REFERENCES `learning_path` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='结业报告与完整学习档案表';

-- =============================================================================
-- 八、站内消息域（1 张表）
-- =============================================================================

CREATE TABLE IF NOT EXISTS `site_message` (
  `id`          BIGINT       NOT NULL AUTO_INCREMENT COMMENT '消息ID',
  `receiver_id` BIGINT       NOT NULL COMMENT '接收用户ID',
  `msg_type`    VARCHAR(32)  NOT NULL COMMENT '类型: PATH_SUBMIT/PATH_REVIEWED/PATH_ADJUSTED/WARNING_ALERT/PATH_REPLANNED',
  `title`       VARCHAR(128) NOT NULL COMMENT '消息标题',
  `content`     VARCHAR(500) NOT NULL COMMENT '消息正文',
  `biz_type`    VARCHAR(24)  DEFAULT NULL COMMENT '关联业务类型: PATH/WARNING/ASSESSMENT',
  `biz_id`      BIGINT       DEFAULT NULL COMMENT '关联业务主键ID',
  `is_read`     TINYINT      NOT NULL DEFAULT 0 COMMENT '是否已读: 0-未读, 1-已读',
  `read_at`     DATETIME     DEFAULT NULL COMMENT '阅读时间',
  `created_at`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '发送时间',
  PRIMARY KEY (`id`),
  KEY `idx_msg_receiver_read` (`receiver_id`, `is_read`, `created_at`),
  CONSTRAINT `fk_msg_receiver` FOREIGN KEY (`receiver_id`) REFERENCES `sys_user` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='站内消息提醒表';

-- =============================================================================
-- 初始默认预警规则配置（管理员可在后台动态调整阈值）
-- =============================================================================
INSERT INTO `warning_rule` (`rule_code`, `rule_name`, `threshold_value`, `unit`, `warning_level`, `enabled`)
VALUES
  ('CONSECUTIVE_INACTIVE_DAYS', '连续未学习天数预警', 3.00, 'DAYS', 'HIGH', 1),
  ('PROGRESS_BEHIND_PCT', '进度落后计划百分比预警', 20.00, 'PERCENT', 'MEDIUM', 1)
ON DUPLICATE KEY UPDATE `updated_at` = CURRENT_TIMESTAMP;

SET FOREIGN_KEY_CHECKS = 1;
