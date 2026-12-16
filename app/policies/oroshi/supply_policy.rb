# frozen_string_literal: true

module Oroshi
  class SupplyPolicy < ApplicationPolicy
    # Admin and VIP have full access
    # Employee has read-only access
    # Supplier can only access their own supplies

    def index?
      user.admin? || user.vip? || user.employee? || user.supplier?
    end

    def show?
      user.admin? || user.vip? || user.employee? || owns_supply?
    end

    # Class-level (`authorize Supply, :create?`): a supplier with any linked supplier
    # record may open entry. For a built supply: only under their own supplier.
    def create?
      return true if user.admin? || user.vip?
      return false unless user.supplier?

      record.is_a?(Class) ? Oroshi::Supplier.exists?(user_id: user.id) : owns_supply?
    end

    def update?
      user.admin? || user.vip? || owns_supply?
    end

    def destroy?
      user.admin? || user.vip?
    end

    class Scope < ApplicationPolicy::Scope
      def resolve
        if user.admin? || user.vip? || user.employee?
          scope.all
        elsif user.supplier?
          # Only supplies of the supplier record(s) linked to this user
          scope.where(supplier_id: Oroshi::Supplier.where(user_id: user.id).select(:id))
        else
          scope.none
        end
      end
    end

    private

    def owns_supply?
      return false unless user.supplier?
      record.supplier&.user_id == user.id
    end
  end
end
