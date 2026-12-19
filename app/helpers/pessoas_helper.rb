# frozen_string_literal: true

module PessoasHelper
  CORES_AVATAR = [
    "bg-sky-100 text-sky-800", "bg-indigo-100 text-indigo-800", "bg-emerald-100 text-emerald-800",
    "bg-amber-100 text-amber-800", "bg-rose-100 text-rose-800", "bg-violet-100 text-violet-800"
  ].freeze

  def avatar_pessoa(pessoa, tamanho: "w-10 h-10 text-sm")
    partes = pessoa.nome.to_s.split.reject { |p| %w[de da do das dos e].include?(p.downcase) }
    iniciais = [partes.first, (partes.last if partes.size > 1)].compact.map { |p| p[0] }.join.upcase
    cor = CORES_AVATAR[pessoa.nome.to_s.sum % CORES_AVATAR.size]

    tag.span(iniciais, class: "inline-flex shrink-0 items-center justify-center rounded-full font-semibold #{tamanho} #{cor}",
                       aria: { hidden: true })
  end

  def telefone_formatado(pessoa)
    numero = pessoa.telefone_normalizado.to_s
    case numero.length
    when 11 then "(#{numero[0, 2]}) #{numero[2, 5]}-#{numero[7, 4]}"
    when 10 then "(#{numero[0, 2]}) #{numero[2, 4]}-#{numero[6, 4]}"
    else pessoa.telefone
    end
  end

  def whatsapp_url(pessoa)
    numero = pessoa.telefone_normalizado.to_s
    "https://wa.me/55#{numero}" if [10, 11].include?(numero.length)
  end
end
