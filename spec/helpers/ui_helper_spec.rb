# frozen_string_literal: true

require "rails_helper"

RSpec.describe UiHelper, type: :helper do
  describe "#ui" do
    it "devolve as classes do componente e falha para nome desconhecido" do
      expect(helper.ui(:botao_primario)).to include("bg-slate-900")
      expect { helper.ui(:inexistente) }.to raise_error(KeyError)
    end
  end

  describe "#ui_botao" do
    it "gera link por padrão, na variante primária" do
      html = helper.ui_botao("+ Novo", "/destino")
      expect(html).to include('<a ', 'href="/destino"', "bg-slate-900", "+ Novo")
      expect(html).to include("min-h-11") # alvo de toque de 44px
    end

    it "gera botão de formulário quando há method" do
      html = helper.ui_botao("Excluir", "/x", variante: :perigo, method: :delete)
      expect(html).to include("<form", "<button", "text-rose-700", 'value="delete"')
    end

    it "aceita classes adicionais sem perder as do componente" do
      expect(helper.ui_botao("Ok", "#", variante: :secundario, class: "ml-2")).to include("border-slate-200", "ml-2")
    end

    it "recusa variante inexistente" do
      expect { helper.ui_botao("x", "#", variante: :fantasma) }.to raise_error(KeyError)
    end
  end

  describe "#ui_pilula" do
    it "usa o tom semântico e a bolinha quando pedida" do
      html = helper.ui_pilula("Ativo", tom: :verde, bolinha: true)
      expect(html).to include("emerald", "rounded-full", "Ativo")
      expect(html.scan("rounded-full").size).to eq(2)
    end

    it "recusa tom fora da paleta" do
      expect { helper.ui_pilula("x", tom: :roxo) }.to raise_error(KeyError)
    end
  end

  describe "#ui_status" do
    it "mostra ativo e inativo com texto, não só cor" do
      expect(helper.ui_status(true)).to include("Ativo", "text-emerald-700")
      expect(helper.ui_status(false)).to include("Inativo", "text-slate-500")
    end
  end

  describe "#ui_lista_vazia" do
    it "mostra a dica só quando informada" do
      expect(helper.ui_lista_vazia("Nada.")).not_to include("text-xs")
      expect(helper.ui_lista_vazia("Nada.", dica: "Cadastre.")).to include("Cadastre.")
    end
  end

  describe "campos de formulário" do
    let(:form) { ActionView::Helpers::FormBuilder.new(:pessoa, Pessoa.new, helper, {}) }

    it "gera rótulo e campo com as classes do guia" do
      html = helper.ui_campo(form, :text_field, :nome, "Nome", required: true, ajuda: "Dica")
      expect(html).to include('for="pessoa_nome"', "Nome", "rounded-xl", "required", "Dica")
      expect(html).to include("focus:ring-sky-600", "text-base") # foco visível; 16px no celular (sem zoom no iPhone)
      expect(html).not_to include("ring-sky-500/20")
    end

    it "marca o rótulo dos campos obrigatórios com asterisco" do
      html = helper.ui_campo(form, :text_field, :nome, "Nome", required: true)
      expect(html).to include('Nome <span class="text-rose-700" aria-hidden="true">*</span>')
      expect(helper.ui_campo(form, :text_field, :nome_completo, "Nome completo")).not_to include("*")
    end

    it "liga a dica ao campo por aria-describedby" do
      html = helper.ui_campo(form, :text_field, :nome, "Nome", ajuda: "Ex.: Dona Lurdes")
      expect(html).to include('aria-describedby="pessoa_nome_ajuda"', 'id="pessoa_nome_ajuda"', "Ex.: Dona Lurdes")
      expect(html).not_to include("aria-invalid")
    end

    context "com erro no campo" do
      before { form.object.errors.add(:nome, :blank) }

      it "mostra a mensagem abaixo do campo, marca aria-invalid e troca a borda inteira" do
        html = helper.ui_campo(form, :text_field, :nome, "Nome", ajuda: "Dica")
        campo = Nokogiri::HTML.fragment(html).at_css("input")
        expect(campo["aria-invalid"]).to eq("true")
        expect(campo["aria-describedby"]).to eq("pessoa_nome_erro pessoa_nome_ajuda")
        expect(campo["class"]).to include("border-rose-500")
        expect(campo["class"]).not_to include("border-slate-300") # sem cor conflitante: a classe inteira é trocada
        expect(campo["data-classe-normal"]).to include("border-slate-300") # para o JS tirar o erro quando o valor ficar válido
        expect(html).not_to include("field_with_errors")
        expect(html).to include('id="pessoa_nome_erro"')
      end

      it "não repete a mensagem quando ela é mostrada pelo grupo (erro_inline: false)" do
        html = helper.ui_campo(form, :text_field, :nome, "Nome", erro_inline: false, descrito_por: "pessoa_nascimento_erro")
        expect(html).to include('aria-invalid="true"', 'aria-describedby="pessoa_nascimento_erro"')
        expect(html).not_to include('id="pessoa_nome_erro"')
      end

      it "vale também para select" do
        form.object.errors.add(:sexo, :blank)
        html = helper.ui_campo_select(form, :sexo, "Sexo", %w[M F])
        expect(html).to include('aria-invalid="true"', 'id="pessoa_sexo_erro"', "border-rose-500")
      end
    end

    it "agrupa campos num fieldset com legenda e junta as mensagens do grupo" do
      form.object.errors.add(:nascimento_dia, "não existe neste mês")
      html = helper.ui_fieldset(form, :nascimento, "Data de nascimento", atributos: %i[nascimento_dia nascimento_mes], ajuda: "Ano opcional") { "CAMPOS".html_safe }
      expect(html).to include("<fieldset", "<legend", "Data de nascimento", "CAMPOS", "Ano opcional")
      expect(html).to include('id="pessoa_nascimento_erro"', "não existe neste mês", 'aria-describedby="pessoa_nascimento_ajuda pessoa_nascimento_erro"')
    end

    it "tem legenda de obrigatório e lista de meses por extenso" do
      expect(helper.ui_legenda_obrigatorio).to include("campo obrigatório")
      expect(helper.ui_meses.first).to eq(["Janeiro", 1])
      expect(helper.ui_meses.size).to eq(12)
    end

    it "liga a dica da caixa de seleção ao campo" do
      html = helper.ui_campo_caixa(form, :ativo, "Ativo", ajuda: "Desmarque para inativar.")
      expect(html).to include('aria-describedby="pessoa_ativo_ajuda"', "Desmarque para inativar.")
    end

    it "recusa tipo de campo desconhecido" do
      expect { helper.ui_campo(form, :banana, :nome, "Nome") }.to raise_error(ArgumentError)
    end

    it "gera select e caixa de seleção" do
      expect(helper.ui_campo_select(form, :sexo, "Sexo", %w[M F], { include_blank: "Não informado" })).to include("<select", "Não informado")
      expect(helper.ui_campo_caixa(form, :ativo, "Ativo")).to include('type="checkbox"', ">Ativo<")
    end
  end
end
