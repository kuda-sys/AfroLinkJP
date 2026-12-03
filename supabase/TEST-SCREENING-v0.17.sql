-- Run only after migration, in SQL Editor; tests pure screening rules, no member mutations.
do $$ begin
 if cardinality(public.afj_listing_risks('Dining table','A wooden table with four chairs in excellent condition. Collection can be arranged in Nagano during the weekend.','5000 JPY','Nagano'))<>0 then raise exception 'Clean listing should pass text-only screening';end if;
 if cardinality(public.afj_listing_risks('Job','Send an upfront fee to receive the full employment contract. More information is available in the listing.','','Tokyo'))=0 then raise exception 'Payment risk not detected';end if;
 if cardinality(public.afj_listing_risks('Offer','Contact me on https://example.invalid for more information about the product and delivery arrangements.','','Tokyo'))=0 then raise exception 'External link not detected';end if;
 if cardinality(public.afj_listing_risks('Offer','Short','',''))=0 then raise exception 'Insufficient information not detected';end if;
end $$;
-- Separate end-to-end checks: see RELEASE-v0.17.md. Do NOT use real member accounts for synthetic listings.
