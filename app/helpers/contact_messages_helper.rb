module ContactMessagesHelper
  STATUS_META = {
    "unread"   => { text: "Sin leer",  badge: "badge--warning" },
    "read"     => { text: "Leído",     badge: "badge--blue" },
    "archived" => { text: "Archivado", badge: "badge--muted" }
  }.freeze

  def contact_message_status_meta(status)
    STATUS_META.fetch(status.to_s, { text: status.to_s.humanize, badge: "badge--muted" })
  end
end
