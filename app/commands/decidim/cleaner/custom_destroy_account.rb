# frozen_string_literal: true

module Decidim
  module Cleaner
    # This command destroys the user's account.
    class CustomDestroyAccount < Decidim::DestroyAccount
      # Destroy a user's account.
      #
      # user - The user to be updated.
      # form - The form with the data.
      def initialize(user, form)
        @user = user
        @form = form
      end

      private

      def destroy_user_account!
        @user.name = ""
        @user.nickname = ""
        @user.email = ""
        @user.personal_url = ""
        @user.about = ""
        @user.delete_reason = @form.delete_reason
        @user.admin = false if @user.admin?
        @user.deleted_at = Time.current
        @user.skip_reconfirmation!
        @user.avatar.purge
        @user.save!

        # Invalidate all sessions after cleaning Decidim::User record to prevent Active Record error
        @user.invalidate_all_sessions!
      end

      def destroy_user_badges
        # User scopes to organization
        # rubocop:disable Decidim/OrganizationScopedFinder
        Decidim::Gamification::BadgeScore.where(user: @user).find_each(&:destroy)
        # rubocop:enable Decidim/OrganizationScopedFinder
      end

      def destroy_user_reports
        # User scopes to organization
        # rubocop:disable Decidim/OrganizationScopedFinder
        Decidim::UserModeration.where(user: @user).find_each(&:destroy)
        # rubocop:enable Decidim/OrganizationScopedFinder
      end

      def destroy_user_likes
        # User scopes to organization
        # rubocop:disable Decidim/OrganizationScopedFinder
        Decidim::Like.where(author: @user).find_each(&:destroy)
        # rubocop:enable Decidim/OrganizationScopedFinder
      end

      def destroy_user_identities
        @user.identities.find_each(&:destroy)
      end

      def destroy_user_versions
        @user.versions.find_each(&:destroy)
      end

      def destroy_user_private_exports
        @user.private_exports.find_each(&:destroy)
      end

      def destroy_user_access_grants
        @user.access_grants.find_each(&:destroy)
      end

      def destroy_user_access_tokens
        @user.access_tokens.find_each(&:destroy)
      end

      def destroy_user_reminders
        @user.reminders.find_each(&:destroy)
      end

      def destroy_user_notifications
        @user.notifications.find_each(&:destroy)
      end

      def destroy_follows
        # Users scope to organization
        # rubocop:disable Decidim/OrganizationScopedFinder
        Decidim::Follow.where(followable: @user).find_each(&:destroy)
        Decidim::Follow.where(user: @user).find_each(&:destroy)
        # rubocop:enable Decidim/OrganizationScopedFinder
      end

      def destroy_member
        # User scopes to organization
        # rubocop:disable Decidim/OrganizationScopedFinder
        Decidim::ParticipatorySpace::Member.where(user: @user).find_each(&:destroy)
        # rubocop:enable Decidim/OrganizationScopedFinder
      end

      def delegate_destroy_to_participatory_spaces
        Decidim.participatory_space_manifests.each do |space_manifest|
          space_manifest.invoke_on_destroy_account(@user)
        end
      end

      # We use memoization in this particular email, as we want to have the data available before the actual anonymization
      def event_arguments
        @event_arguments ||= {
          user_id: @user.id,
          user_email: @user.email,
          user_name: @user.name,
          locale: @user.locale,
          organization: @user.organization
        }
      end
    end
  end
end
