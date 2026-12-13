-- Run once in Supabase > SQL Editor
create sequence property_no;
create table properties(
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users on delete cascade,
  code text unique not null default 'PB-'||lpad(nextval('property_no')::text,4,'0'),
  public_token uuid unique not null default gen_random_uuid(),
  title text not null check(length(trim(title))>0),
  category text not null check(category in('Plot','Villa','Flat')),
  status text not null default 'Draft' check(status in('Draft','Available','Reserved','Sold')),
  description text, highlights text, state text, district text, city text, locality text,
  address text, maps_url text, gps text, landmarks text,
  area numeric check(area>0), area_unit text default 'sqft',
  built_up numeric, carpet numeric, bedrooms int, bathrooms int, floors int,
  facing text, road_access text, amenities text[] default '{}',
  price numeric check(price>=0), extra_charges text, show_price boolean default true,
  contact_phone text, contact_email text,
  published boolean default false, archived boolean default false,
  created_at timestamptz default now(), updated_at timestamptz default now());

create table property_private(
  property_id uuid primary key references properties on delete cascade,
  owner_name text, owner_phone text, owner_email text, broker text,
  owner_price numeric, negotiation text, brokerage text, notes text);

create table property_media(
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references properties on delete cascade,
  path text unique not null, section text not null, is_public boolean default false,
  is_cover boolean default false, created_at timestamptz default now());

create table property_enquiries(
  id uuid primary key default gen_random_uuid(),
  property_id uuid not null references properties on delete cascade,
  name text not null, phone text not null, message text,
  created_at timestamptz default now());

create index on properties(owner_id);
create index on property_media(property_id);
create index on property_enquiries(property_id);

create function touch() returns trigger language plpgsql as
$$begin new.updated_at=now(); return new; end$$;
create trigger t before update on properties for each row execute function touch();

create function owns(p uuid) returns boolean language sql security definer set search_path=public as
$$select exists(select 1 from properties where id=p and owner_id=auth.uid())$$;

alter table properties enable row level security;
alter table property_private enable row level security;
alter table property_media enable row level security;
alter table property_enquiries enable row level security;
create policy own on properties for all using(owner_id=auth.uid()) with check(owner_id=auth.uid());
create policy own on property_private for all using(owns(property_id)) with check(owns(property_id));
create policy own on property_media for all using(owns(property_id))
  with check(owns(property_id) and split_part(path,'/',1)=auth.uid()::text);
create policy own on property_enquiries for all using(owns(property_id)) with check(owns(property_id));

-- The only public read: published, public-safe fields
create function public_book(t uuid) returns json language sql security definer set search_path=public as
$$select (to_jsonb(p) - array['id','owner_id','public_token','price']
  || jsonb_build_object('price',case when p.show_price then p.price end,
   'media',(select coalesce(jsonb_agg(jsonb_build_object('path',m.path,'section',m.section,'is_cover',m.is_cover) order by m.created_at),'[]')
            from property_media m where m.property_id=p.id and m.is_public and m.section<>'Documents')))::json
 from properties p where public_token=t and published and not archived$$;

create function enquire(t uuid,n text,ph text,msg text) returns void language plpgsql security definer set search_path=public as
$$declare pid uuid; begin
 select id into pid from properties where public_token=t and published and not archived;
 if pid is null or length(trim(n))<2 or ph !~ '^[0-9+ -]{8,16}$' or length(msg)>1000 then raise exception 'Invalid enquiry'; end if;
 insert into property_enquiries(property_id,name,phone,message) values(pid,n,ph,msg);
end$$;

create function media_is_public(f text) returns boolean language sql security definer set search_path=public as
$$select exists(select 1 from property_media m join properties p on p.id=m.property_id
 where m.path=f and m.is_public and m.section<>'Documents' and p.published and not p.archived)$$;

insert into storage.buckets(id,name,public) values('media','media',false);
create policy media_owner on storage.objects for all to authenticated
  using(bucket_id='media' and (storage.foldername(name))[1]=auth.uid()::text)
  with check(bucket_id='media' and (storage.foldername(name))[1]=auth.uid()::text);
create policy media_public on storage.objects for select
  using(bucket_id='media' and public.media_is_public(name));
