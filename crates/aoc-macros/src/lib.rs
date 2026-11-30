use proc_macro::TokenStream;
use quote::{format_ident, quote};
use syn::{
    Error, Expr, ExprLit, ItemStruct, Lit, LitInt, Token, parse::Parser, parse_macro_input,
    punctuated::Punctuated, spanned::Spanned,
};

#[proc_macro_attribute]
pub fn day(attr: TokenStream, item: TokenStream) -> TokenStream {
    let item = parse_macro_input!(item as ItemStruct);
    match expand(attr, item) {
        Ok(ts) => ts.into(),
        Err(e) => e.to_compile_error().into(),
    }
}

fn expand(attr: TokenStream, item: ItemStruct) -> syn::Result<proc_macro2::TokenStream> {
    let args = Punctuated::<Expr, Token![,]>::parse_terminated.parse(attr)?;
    let mut args = args.into_iter();

    let day: LitInt = match args.next() {
        Some(Expr::Lit(ExprLit {
            lit: Lit::Int(i), ..
        })) => i,
        other => {
            return Err(Error::new(
                other.map_or(proc_macro2::Span::call_site(), |e| e.span()),
                "expected day number, e.g. #[day(1)]",
            ));
        }
    };
    let day_num: u8 = day.base10_parse()?;
    if !(1..=25).contains(&day_num) {
        return Err(Error::new(day.span(), "day must be in 1..=25"));
    }

    let (mut part1, mut part2) = (None, None);
    for arg in args {
        let Expr::Assign(assign) = &arg else {
            return Err(Error::new(
                arg.span(),
                "expected `part1 = ...` or `part2 = ...`",
            ));
        };
        let key = match &*assign.left {
            Expr::Path(p) if p.path.is_ident("part1") => &mut part1,
            Expr::Path(p) if p.path.is_ident("part2") => &mut part2,
            other => return Err(Error::new(other.span(), "expected `part1` or `part2`")),
        };
        let value = match &*assign.right {
            Expr::Lit(ExprLit {
                lit: Lit::Str(s), ..
            }) => s.value(),
            Expr::Lit(ExprLit {
                lit: Lit::Int(i), ..
            }) => i.base10_digits().to_string(),
            other => {
                return Err(Error::new(
                    other.span(),
                    "expected a string or integer literal",
                ));
            }
        };
        *key = Some(value);
    }

    let name = &item.ident;
    let opt = |v: &Option<String>| match v {
        Some(s) => quote!(::core::option::Option::Some(#s)),
        None => quote!(::core::option::Option::None),
    };
    let (exp1, exp2) = (opt(&part1), opt(&part2));

    let test_fn = |part: u8, expected: &Option<String>| {
        let expected = expected.as_ref()?;
        let fn_name = format_ident!("example_part{part}");
        let call = format_ident!("part{part}");
        Some(quote! {
            #[test]
            fn #fn_name() {
                let input = ::aoc::example_input(#day_num, #part)
                    .unwrap_or_else(|e| panic!("{e}"));
                let got = ::std::string::ToString::to_string(
                    &<super::#name as ::aoc::Solution>::#call(input),
                );
                assert_eq!(got, #expected);
            }
        })
    };
    let tests: Vec<_> = [test_fn(1, &part1), test_fn(2, &part2)]
        .into_iter()
        .flatten()
        .collect();
    let test_mod = format_ident!("__aoc_examples_{}", name.to_string().to_lowercase());
    let test_mod = (!tests.is_empty()).then(|| {
        quote! {
            #[cfg(test)]
            mod #test_mod { #(#tests)* }
        }
    });

    Ok(quote! {
        #item

        ::aoc::inventory::submit! {
            ::aoc::DayEntry {
                day: #day_num,
                name: ::core::stringify!(#name),
                part1: |input| ::std::string::ToString::to_string(
                    &<#name as ::aoc::Solution>::part1(input),
                ),
                part2: |input| ::std::string::ToString::to_string(
                    &<#name as ::aoc::Solution>::part2(input),
                ),
                expected: [#exp1, #exp2],
            }
        }

        #test_mod
    })
}
