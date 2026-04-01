#!/usr/bin/env python3
# contacts.py — search and add contacts
# Usage:
#   Search:  python3 contacts.py search "Tony Elsdon"
#   Add:     python3 contacts.py add --name "Tony Elsdon" --email "tony@example.com" --phone "07700000000"

import sys
import time
import Contacts

def get_store() -> Contacts.CNContactStore:
    """Create and return an authorized contact store.

    Returns:
        Authorized CNContactStore instance.
    """
    store = Contacts.CNContactStore.alloc().init()
    store.requestAccessForEntityType_completionHandler_(Contacts.CNEntityTypeContacts, lambda g, e: None)
    time.sleep(0.5)
    return store


def search(name: str) -> None:
    """Search contacts by name and print matching results.

    Args:
        name: Name or name fragment to search for.
    """
    store = get_store()
    keys = [
        Contacts.CNContactGivenNameKey,
        Contacts.CNContactFamilyNameKey,
        Contacts.CNContactEmailAddressesKey,
        Contacts.CNContactPhoneNumbersKey,
    ]
    predicate = Contacts.CNContact.predicateForContactsMatchingName_(name)
    try:
        result = store.unifiedContactsMatchingPredicate_keysToFetch_error_(predicate, keys, None)
        contacts = result[0] if isinstance(result, tuple) else result
    except Exception as err:
        print(f"Error: {err}")
        return

    if not contacts or len(contacts) == 0:
        print(f"No contacts found for '{name}'")
        return

    for c in list(contacts):
        full_name = f"{c.givenName()} {c.familyName()}".strip()
        print(f"Name: {full_name}")
        for email_entry in c.emailAddresses():
            print(f"  Email: {email_entry.value()}")
        for phone_entry in c.phoneNumbers():
            print(f"  Phone: {phone_entry.value().stringValue()}")
        print()


def add(name: str, email: str | None = None, phone: str | None = None) -> None:
    """Add a new contact.

    Args:
        name: Full name (split on first space into given/family).
        email: Optional email address.
        phone: Optional phone number.
    """
    store = get_store()
    parts = name.strip().split(" ", 1)
    first = parts[0]
    last = parts[1] if len(parts) > 1 else ""

    contact = Contacts.CNMutableContact.alloc().init()
    contact.setGivenName_(first)
    contact.setFamilyName_(last)

    if email:
        email_value = Contacts.CNLabeledValue.labeledValueWithLabel_value_(
            Contacts.CNLabelWork, email
        )
        contact.setEmailAddresses_([email_value])

    if phone:
        phone_number = Contacts.CNPhoneNumber.phoneNumberWithStringValue_(phone)
        phone_value = Contacts.CNLabeledValue.labeledValueWithLabel_value_(
            Contacts.CNLabelPhoneNumberMobile, phone_number
        )
        contact.setPhoneNumbers_([phone_value])

    save_request = Contacts.CNSaveRequest.alloc().init()
    save_request.addContact_toContainerWithIdentifier_(contact, None)

    try:
        store.executeSaveRequest_error_(save_request, None)
        print(f"Contact added: {name}")
        if email:
            print(f"  Email: {email}")
        if phone:
            print(f"  Phone: {phone}")
    except Exception as e:
        print(f"Error saving contact: {e}")

if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Usage: contacts.py search <name>")
        print("       contacts.py add --name <name> [--email <email>] [--phone <phone>]")
        sys.exit(1)

    cmd = sys.argv[1]

    if cmd == "search":
        search(" ".join(sys.argv[2:]))

    elif cmd == "add":
        args = sys.argv[2:]
        name = email = phone = None
        for i, a in enumerate(args):
            if a == "--name" and i + 1 < len(args):
                name = args[i + 1]
            elif a == "--email" and i + 1 < len(args):
                email = args[i + 1]
            elif a == "--phone" and i + 1 < len(args):
                phone = args[i + 1]
        if not name:
            print("--name is required")
            sys.exit(1)
        add(name, email, phone)
