-- Arcsen Private QA | post-M9 live integration candidate. Fixture mode default; opt-in server relay only.
-- Fixture only. No external integrations or automatic mounting.
-- Use as ONE LocalScript (approved QA ScreenGui) or one host-required ModuleScript.
-- See Arcsen_Private_QA_Single_File_Start_TH.md.
-- Base: Arcsen_M9_Consolidated_Acceptance.zip (SHA-256 in verification).
-- Each original source body is preserved verbatim. The local require resolver
-- selects the existing relative-import branch (script=nil). No dynamic code,
-- platform bypass, remote require, or automatic host discovery.
local factories = {}

