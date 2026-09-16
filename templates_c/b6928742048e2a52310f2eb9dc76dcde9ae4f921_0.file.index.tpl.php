<?php
/* Smarty version 3.1.29, created on 2016-08-02 23:06:52
  from "/Users/enrico/Progetti/php/www.enricod.it/webapp/templates/index.tpl" */

if ($_smarty_tpl->smarty->ext->_validateCompiled->decodeProperties($_smarty_tpl, array (
  'has_nocache_code' => false,
  'version' => '3.1.29',
  'unifunc' => 'content_57a10b6ca81155_64924650',
  'file_dependency' => 
  array (
    'b6928742048e2a52310f2eb9dc76dcde9ae4f921' => 
    array (
      0 => '/Users/enrico/Progetti/php/www.enricod.it/webapp/templates/index.tpl',
      1 => 1470172010,
      2 => 'file',
    ),
  ),
  'includes' => 
  array (
    'file:header.tpl' => 1,
    'file:footer.tpl' => 1,
  ),
),false)) {
function content_57a10b6ca81155_64924650 ($_smarty_tpl) {
$_smarty_tpl->smarty->ext->configLoad->_loadConfigFile($_smarty_tpl, "test.conf", "setup", 0);
?>

<?php $_smarty_tpl->smarty->ext->_subtemplate->render($_smarty_tpl, "file:header.tpl", $_smarty_tpl->cache_id, $_smarty_tpl->compile_id, 0, $_smarty_tpl->cache_lifetime, array('title'=>'foo'), 0, false);
?>





<!-- Full Page Image Background Carousel Header -->
<header id="myCarousel" class="carousel slide">
    <!-- Indicators -->
    <ol class="carousel-indicators">
      <?php
$_from = $_smarty_tpl->tpl_vars['images']->value;
if (!is_array($_from) && !is_object($_from)) {
settype($_from, 'array');
}
$__foreach_v_0_saved_item = isset($_smarty_tpl->tpl_vars['v']) ? $_smarty_tpl->tpl_vars['v'] : false;
$_smarty_tpl->tpl_vars['v'] = new Smarty_Variable();
$_smarty_tpl->tpl_vars['v']->index=-1;
$_smarty_tpl->tpl_vars['v']->_loop = false;
foreach ($_from as $_smarty_tpl->tpl_vars['v']->value) {
$_smarty_tpl->tpl_vars['v']->_loop = true;
$_smarty_tpl->tpl_vars['v']->index++;
$__foreach_v_0_saved_local_item = $_smarty_tpl->tpl_vars['v'];
?>
      <li data-target="#myCarousel" data-slide-to="<?php echo $_smarty_tpl->tpl_vars['i']->index;?>
" <?php if ($_smarty_tpl->tpl_vars['v']->index == 0) {?>class="active"<?php }?>></li>
      <?php
$_smarty_tpl->tpl_vars['v'] = $__foreach_v_0_saved_local_item;
}
if ($__foreach_v_0_saved_item) {
$_smarty_tpl->tpl_vars['v'] = $__foreach_v_0_saved_item;
}
?>
    </ol>



    <!-- Wrapper for Slides -->
    <div class="carousel-inner">


      <?php
$_from = $_smarty_tpl->tpl_vars['images']->value;
if (!is_array($_from) && !is_object($_from)) {
settype($_from, 'array');
}
$__foreach_v_1_saved_item = isset($_smarty_tpl->tpl_vars['v']) ? $_smarty_tpl->tpl_vars['v'] : false;
$_smarty_tpl->tpl_vars['v'] = new Smarty_Variable();
$_smarty_tpl->tpl_vars['v']->index=-1;
$_smarty_tpl->tpl_vars['v']->_loop = false;
foreach ($_from as $_smarty_tpl->tpl_vars['v']->value) {
$_smarty_tpl->tpl_vars['v']->_loop = true;
$_smarty_tpl->tpl_vars['v']->index++;
$__foreach_v_1_saved_local_item = $_smarty_tpl->tpl_vars['v'];
?>
      <div class="item <?php if ($_smarty_tpl->tpl_vars['v']->index == 0) {?>active<?php }?>">
          <!-- Set the first background image using inline CSS below. -->
          <div class="fill" style="background-image:url('photographs/portfolio/<?php echo $_smarty_tpl->tpl_vars['v']->value;?>
');"></div>
          <div class="carousel-caption">
              <h2>&nbsp;</h2>
          </div>
      </div>
      <?php
$_smarty_tpl->tpl_vars['v'] = $__foreach_v_1_saved_local_item;
}
if ($__foreach_v_1_saved_item) {
$_smarty_tpl->tpl_vars['v'] = $__foreach_v_1_saved_item;
}
?>

    </div>

    <!-- Controls -->
    <a class="left carousel-control" href="#myCarousel" data-slide="prev">
        <span class="icon-prev"></span>
    </a>
    <a class="right carousel-control" href="#myCarousel" data-slide="next">
        <span class="icon-next"></span>
    </a>

</header>
<div class="container">

</div><!-- /.container -->


<?php echo '<script'; ?>
>
$('.carousel').carousel({
    interval: 5000 //changes the speed
})
<?php echo '</script'; ?>
>

<?php $_smarty_tpl->smarty->ext->_subtemplate->render($_smarty_tpl, "file:footer.tpl", $_smarty_tpl->cache_id, $_smarty_tpl->compile_id, 0, $_smarty_tpl->cache_lifetime, array(), 0, false);
?>

<?php }
}
