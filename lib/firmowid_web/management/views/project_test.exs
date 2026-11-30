defmodule FirmowidWeb.Management.Views.ProjectTest do
  @moduledoc false
  use FirmowidWeb.ConnCase, async: true
  use Gettext, backend: Firmowid.Gettext

  import Firmowid.AccountsFixtures
  import Firmowid.TimetrackerFixtures
  import Phoenix.LiveViewTest

  alias Firmowid.Analysis.EntityTag
  alias Firmowid.Invoicing.CostInvoice
  alias Firmowid.Scope
  alias Firmowid.Timetracker.Project

  test "renders budget card without a budget spending link", %{conn: conn} do
    admin = admin_fixture()
    scope = current_scope(admin)

    {:ok, project} =
      Project.create(
        %{
          name: unique_project_name(),
          budget_kind: :hours,
          budget_scope: :monthly,
          budget_limit: Decimal.new("100")
        },
        scope: scope
      )

    conn = log_in_user(conn, admin)

    assert {:ok, _view, html} = live(conn, ~p"/zarzadzanie/projekty/#{project.id}")

    assert html =~ gettext("Hours budget")
    refute html =~ gettext("View budget spending")
    refute html =~ "wykorzystanie-budzetu"
  end

  test "hides tagged cost invoices for hours budgets", %{conn: conn} do
    admin = admin_fixture()
    scope = current_scope(admin)

    {:ok, project} =
      Project.create(
        %{
          name: unique_project_name(),
          budget_kind: :hours,
          budget_scope: :monthly,
          budget_limit: Decimal.new("100")
        },
        scope: scope
      )

    conn = log_in_user(conn, admin)

    assert {:ok, _view, html} = live(conn, ~p"/zarzadzanie/projekty/#{project.id}")

    refute html =~ gettext("Tagged cost invoices")
  end

  test "renders tagged cost invoices for amount budgets", %{conn: conn} do
    admin = admin_fixture()
    scope = current_scope(admin)

    {:ok, project} =
      Project.create(
        %{
          name: unique_project_name(),
          budget_kind: :amount,
          budget_scope: :monthly,
          budget_limit: Decimal.new("1000")
        },
        scope: scope
      )

    invoice = cost_invoice!(admin, %{sale_date: Date.utc_today(), issue_date: Date.utc_today()})

    EntityTag.set_entity_project_tags!(
      %{
        entity_type: :cost_invoice,
        resource_id: invoice.id,
        tag_definition_ids: [project.tag_definition_id]
      },
      scope: scope
    )

    conn = log_in_user(conn, admin)

    assert {:ok, _view, html} = live(conn, ~p"/zarzadzanie/projekty/#{project.id}")

    assert html =~ gettext("Tagged cost invoices")
    assert html =~ invoice.seller_display_name
    assert html =~ "123,45 zł"
  end

  defp current_scope(admin) do
    %Scope{actor: admin, tenant: admin.member.organization_id}
  end

  defp cost_invoice!(admin, attrs \\ %{}) do
    Ash.Seed.seed!(
      CostInvoice,
      Map.merge(
        %{
          seller: "Supplier Sp. z o.o.",
          seller_display_name: "Supplier",
          sale_date: Date.utc_today(),
          issue_date: Date.utc_today(),
          due_date: Date.shift(Date.utc_today(), day: 14),
          amount: Money.new!("PLN", "-123.45"),
          description: "Project test invoice",
          invoice_identifier: "FV/PROJECT/#{System.unique_integer([:positive])}",
          skip_invoicing: false,
          organization_id: admin.member.organization_id
        },
        attrs
      )
    )
  end
end