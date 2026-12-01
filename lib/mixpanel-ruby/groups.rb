require 'date'
require 'json'
require 'time'

require 'mixpanel-ruby/consumer'
require 'mixpanel-ruby/error'
require 'mixpanel-ruby/identity'

module Mixpanel

  # Handles formatting Mixpanel group updates and
  # sending them to the consumer. You will rarely need
  # to instantiate this class directly- to send
  # group updates, use Mixpanel::Tracker#groups
  #
  #     tracker = Mixpanel::Tracker.new(YOUR_MIXPANEL_TOKEN)
  #     tracker.groups.set(...) or .set_once(..), or .delete(...) etc.
  #
  # == Hierarchical groups
  #
  # Hierarchical groups projects require a top-level $company_id on every
  # group profile update, including the company's own profile and user
  # profiles. State it on each call, as $company_id in optional_params:
  #
  #     tracker = Mixpanel::Tracker.new(YOUR_MIXPANEL_TOKEN, hierarchical_groups: true)
  #     tracker.groups.set('department', 'finance', department_properties, nil, {'$company_id' => 'acme'})
  #     # The company's own profile names the company twice
  #     tracker.groups.set('$company_id', 'acme', company_properties, nil, {'$company_id' => 'acme'})
  #
  # On a hierarchical groups tracker, an update with no $company_id in
  # optional_params raises Mixpanel::CompanyRequiredError, and a $company_id
  # there that is not a String or an Integer, is only whitespace, or contains
  # a |, raises Mixpanel::InvalidIdentityError. The $company_id is sent as a string.
  # An update to group key '$company_id' whose group id is not that company
  # raises Mixpanel::InvalidIdentityError.
  class Groups

    # You likely won't need to instantiate instances of Mixpanel::Groups
    # directly. The best way to get an instance of Mixpanel::Groups is
    #
    #     tracker = Mixpanel::Tracker.new(YOUR_MIXPANEL_TOKEN)
    #     tracker.groups # An instance of Mixpanel::Groups
    #
    def initialize(token, error_handler=nil, hierarchical_groups: false, &block)
      @token = token
      @error_handler = error_handler || ErrorHandler.new
      @hierarchical_groups = hierarchical_groups ? true : false

      if block
        @sink = block
      else
        consumer = Consumer.new
        @sink = consumer.method(:send!)
      end
    end

    # Sets properties on a group record. Takes a Hash with string
    # keys, and values that are strings, numbers, booleans, or
    # DateTimes
    #
    #    tracker = Mixpanel::Tracker.new(YOUR_MIXPANEL_TOKEN)
    #    # Sets properties on group with id "1234"
    #    tracker.groups.set("GROUP KEY", "1234", {
    #        'company' => 'Acme',
    #        'plan' => 'Premium',
    #        'Sign-Up Date' => DateTime.now
    #    });
    #
    # If you provide an ip argument, \Mixpanel will use that
    # ip address for geolocation (rather than the ip of your server)
    def set(group_key, group_id, properties, ip=nil, optional_params={})
      properties = fix_property_dates(properties)
      require_params_match(group_key, group_id, optional_params)
      message = {
        '$group_key' => group_key,
        '$group_id' => group_id,
        '$set' => properties,
      }.merge(optional_params)
      message['$ip'] = ip if ip

      update(message)
    end

    # set_once works just like #set, but will only change the
    # value of properties if they are not already present
    # in the group. That means you can call set_once many times
    # without changing an original value.
    #
    #    tracker = Mixpanel::Tracker.new(YOUR_MIXPANEL_TOKEN)
    #    tracker.groups.set_once("GROUP KEY", "1234", {
    #        'First Login Date': DateTime.now
    #    });
    #
    def set_once(group_key, group_id, properties, ip=nil, optional_params={})
      properties = fix_property_dates(properties)
      require_params_match(group_key, group_id, optional_params)
      message = {
        '$group_key' => group_key,
        '$group_id' => group_id,
        '$set_once' => properties,
      }.merge(optional_params)
      message['$ip'] = ip if ip

      update(message)
    end

    # Removes a specific value in a list property
    #
    #    tracker = Mixpanel::Tracker.new(YOUR_MIXPANEL_TOKEN)
    #
    #    # removes "socks" from the "Items purchased" list property
    #    # for the specified group
    #    tracker.groups.remove("GROUP KEY", "1234", { 'Items purchased' => 'socks' })
    #
    def remove(group_key, group_id, properties, ip=nil, optional_params={})
      properties = fix_property_dates(properties)
      require_params_match(group_key, group_id, optional_params)
      message = {
        '$group_key' => group_key,
        '$group_id' => group_id,
        '$remove' => properties,
      }.merge(optional_params)
      message['$ip'] = ip if ip

      update(message)
    end

    # Set union on list valued properties.
    # Associates a list containing all elements of a given list,
    # and all elements currently in a list associated with the given
    # property. After a union, every element in the list associated
    # with a property will be unique.
    #
    #    tracker = Mixpanel::Tracker.new(YOUR_MIXPANEL_TOKEN)
    #    tracker.groups.union("GROUP KEY", "1234", {
    #        'Levels Completed' => ['Suffragette City']
    #    });
    #
    def union(group_key, group_id, properties, ip=nil, optional_params={})
      properties = fix_property_dates(properties)
      require_params_match(group_key, group_id, optional_params)
      message = {
        '$group_key' => group_key,
        '$group_id' => group_id,
        '$union' => properties,
      }.merge(optional_params)
      message['$ip'] = ip if ip

      update(message)
    end

    # Removes properties and their values from a group.
    #
    #    tracker = Mixpanel::Tracker.new(YOUR_MIXPANEL_TOKEN)
    #
    #    # removes a single property and its value from a group
    #    tracker.groups.unset("GROUP KEY", "1234", "Overdue Since")
    #
    #    # removes multiple properties and their values from a group
    #    tracker.groups.unset("GROUP KEY",
    #                         "1234",
    #                         ["Overdue Since", "Paid Date"])
    #
    def unset(group_key, group_id, properties, ip=nil, optional_params={})
      properties = [properties] unless properties.is_a?(Array)
      require_params_match(group_key, group_id, optional_params)
      message = {
        '$group_key' => group_key,
        '$group_id' => group_id,
        '$unset' => properties,
      }.merge(optional_params)
      message['$ip'] = ip if ip

      update(message)
    end

    # Permanently delete a group from \Mixpanel groups analytics (all group
    # properties on events stay)
    def delete_group(group_key, group_id, optional_params={})
      require_params_match(group_key, group_id, optional_params)
      update({
        '$group_key' => group_key,
        '$group_id' => group_id,
        '$delete' => '',
      }.merge(optional_params))
    end

    # Send a generic update to \Mixpanel groups analytics.
    # Caller is responsible for formatting the update message, as
    # documented in the \Mixpanel HTTP specification, and passing
    # the message as a dict to #update. This
    # method might be useful if you want to use very new
    # or experimental features of groups analytics from Ruby
    # The \Mixpanel HTTP tracking API is documented at
    # https://mixpanel.com/help/reference/http
    #
    # On a hierarchical groups tracker, raises Mixpanel::UnsupportedOperationError
    # for an operation /groups lacks (anything but $set, $set_once, $unset,
    # $union, $remove or $delete), Mixpanel::UnsupportedOperationError for a message with an
    # $ignore_alias or $distinct_id key, which /groups rejects, and
    # Mixpanel::CompanyRequiredError if the message has no non-empty
    # $company_id. It raises Mixpanel::InvalidIdentityError for a '$company_id'
    # group whose $group_id differs (as a string) from that company, since the
    # top-level $company_id would win and update the other company's profile.
    def update(message)
      unsupported = @hierarchical_groups ? HierarchicalGroups.unsupported_operations(message) : []
      unless unsupported.empty?
        raise UnsupportedOperationError, "#{unsupported.first} is not supported for group profiles on " \
          "hierarchical groups projects. Supported operations are " \
          "#{HierarchicalGroups::GROUP_OPERATIONS.join(', ')}."
      end

      require_no_rejected_keys(message) if @hierarchical_groups
      HierarchicalGroups.require_param_matches(message, '$token', @token) if @hierarchical_groups
      data = {
        '$token' => @token,
        '$time' =>  (Time.now.to_f * 1000).to_i,
      }.merge(message)

      company_id = message['$company_id']
      HierarchicalGroups.require_valid_company_param(company_id) if @hierarchical_groups
      if @hierarchical_groups && (company_id.nil? || company_id == '')
        raise CompanyRequiredError, 'Group profile updates for hierarchical groups projects require a ' \
          "company. Pass it as {'$company_id' => company_id} in optional_params. Nothing to send for group " \
          "#{message['$group_key']}=#{message['$group_id']}"
      end
      # The top-level $company_id wins over $group_id for a company group, so a
      # mismatch would silently update the wrong company's profile.
      if @hierarchical_groups && message['$group_key'] == '$company_id' &&
         !HierarchicalGroups.same_company?(company_id, message['$group_id'])
        raise InvalidIdentityError, "Group $company_id=#{message['$group_id']} does not match company #{company_id}. " \
          "A company profile is updated with the same company as group id and as $company_id in optional_params. " \
          'Nothing sent'
      end
      # Mixpanel reads $company_id only as a string, so an Integer company
      # given in optional_params is sent as one.
      data['$company_id'] = HierarchicalGroups.wire_id(company_id) if @hierarchical_groups

      message = {'data' => data}

      ret = true
      begin
        @sink.call(:group_update, message.to_json)
      rescue MixpanelError => e
        @error_handler.handle(e)
        ret = false
      end

      ret
    end

    private

    # /groups rejects a whole message carrying $ignore_alias or $distinct_id,
    # so on a hierarchical groups tracker either raises Mixpanel::UnsupportedOperationError rather
    # than sending a message that is dropped. Keys match as strings.
    def require_no_rejected_keys(message)
      message.each_key do |key|
        case key.to_s
        when '$ignore_alias'
          raise UnsupportedOperationError, '$ignore_alias is not supported on profile updates for hierarchical groups ' \
            'projects, which have no aliases; /groups rejects a message with it. Nothing sent'
        when '$distinct_id'
          raise UnsupportedOperationError, '$distinct_id is not supported on group profile updates for hierarchical ' \
            'groups projects, which name the profile by $group_key and $group_id; /groups rejects a ' \
            'message with it. Nothing sent'
        end
      end
    end

    # On a hierarchical groups tracker, an optional param naming a different
    # group than the method's group_key and group_id raises Mixpanel::InvalidIdentityError.
    def require_params_match(group_key, group_id, optional_params)
      return unless @hierarchical_groups
      HierarchicalGroups.require_param_matches(optional_params, '$group_key', group_key)
      HierarchicalGroups.require_param_matches(optional_params, '$group_id', group_id)
    end

    def fix_property_dates(properties)
      properties.inject({}) do |ret, (key, value)|
        value = value.respond_to?(:new_offset) ? value.new_offset('0') : value
        value = value.respond_to?(:utc) ? value.utc : value  # Handle ActiveSupport::TimeWithZone

        ret[key] = value.respond_to?(:strftime) ? value.strftime('%Y-%m-%dT%H:%M:%S') : value
        ret
      end
    end
  end
end
