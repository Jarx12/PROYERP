module DocumentsHelper
  def document_visibility_label(visibility)
    case visibility.to_s
    when "private_access"
      "🔒 Privado"
    when "public_read"
      "👁️ Público (Solo lectura)"
    when "public_read_write"
      "✏️ Público (Lectura/Escritura)"
    else
      visibility.to_s.humanize
    end
  end

  def document_visibility_badge_class(visibility)
    case visibility.to_s
    when "private_access"
      "badge--danger"
    when "public_read"
      "badge--blue"
    when "public_read_write"
      "badge--success"
    else
      "badge--muted"
    end
  end

  def document_visibility_options
    [
      [ "🔒 Privado (Solo tú y el administrador)", "private_access" ],
      [ "👁️ Público — Solo lectura (Todos pueden ver y descargar)", "public_read" ],
      [ "✏️ Público — Lectura y escritura (Todos con permiso pueden editar)", "public_read_write" ]
    ]
  end
end
