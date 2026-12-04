output "android_app_id" {
  description = "Firebase Android registration ID."
  value       = google_firebase_android_app.push.app_id
  sensitive   = true
}

output "android_config_base64" {
  description = "Provider-generated public Android config, kept out of public source."
  value       = data.google_firebase_android_app_config.push.config_file_contents
  sensitive   = true
}
